package com.nextrep.nextrep.widget

import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.nio.file.Files
import java.util.Collections
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger

/**
 * Phase 13E2 review, F3: the coordinator's failure boundaries, on a real
 * single thread. Whatever fails (storage, the engine, a render, the reply
 * to Dart), no job ends the process or the queue, every invalidation is
 * answered exactly once and truthfully, and no hold outlives its
 * operation.
 *
 * The orchestration above it (Dart's `withArcWidgetInvalidated` around
 * restore, Restart, Arc deletion and Cancel Setup) is tested in
 * test/features/arc_widget/arc_widget_lifecycle_test.dart; this is the
 * native half of the same sequence.
 */
class WidgetFailureBoundaryTest {
    private val root: File = Files.createTempDirectory("widget-failures").toFile()
    private val files = WidgetFiles(root)
    private val ops = FaultyOps()
    private val trace: MutableList<String> = Collections.synchronizedList(mutableListOf())
    private val jobs = Executors.newSingleThreadExecutor { Thread(it, "coordinator") }
    private val renders = AtomicInteger()

    @Volatile
    private var renderFailure: RuntimeException? = null

    @Volatile
    private var renderOutcome = RenderOutcome(1, 1, 0)

    private val coordinator = WidgetCommandCoordinator(
        store = AtomicSnapshotStore(files, ops),
        render = {
            renders.incrementAndGet()
            renderFailure?.let { throw it }
            renderOutcome
        },
        executor = jobs,
        trace = { trace += it },
    )

    /** An engine answering from a queue; a build can be held at a gate, or throw. */
    private class Engine : SnapshotSource {
        val answers = java.util.concurrent.LinkedBlockingDeque<String>()

        @Volatile
        var gate: CountDownLatch? = null
        val building = CountDownLatch(1)

        @Volatile
        var failure: RuntimeException? = null

        override fun build(timeoutMs: Long): BuildResult {
            building.countDown()
            gate?.await(5, TimeUnit.SECONDS)
            failure?.let { throw it }
            return BuildResult.Built(answers.pollFirst() ?: SnapshotFixture.json())
        }
    }

    private val engine = Engine()
    private val old = SnapshotFixture.json()
    private val newer = SnapshotFixture.json(sessionId = 8)

    @After
    fun cleanUp() {
        jobs.shutdownNow()
        root.deleteRecursively()
    }

    /** Waits for the queue, including the publish a release job enqueues. */
    private fun settle() = repeat(3) { jobs.submit { }.get(5, TimeUnit.SECONDS) }

    /** The published snapshot as Dart built it (the coordinator's render token taken out). */
    private fun snapshot(): String? =
        if (files.snapshot.exists()) SnapshotFixture.untokenized(files.snapshot.readText()) else null

    /** Dart's side of one invalidation: the answer, counted. */
    private class Answer {
        val count = AtomicInteger()

        @Volatile
        var value: Boolean? = null
        val latch = CountDownLatch(1)
        fun done(v: Boolean) {
            count.incrementAndGet()
            value = v
            latch.countDown()
        }
    }

    @Test
    fun theDestructiveSequenceInOrder() {
        // 1. The previous snapshot exists.
        coordinator.attach(engine)
        engine.answers += old
        coordinator.requestPublish("launch")
        settle()
        assertEquals(old, snapshot())
        // 2. An older publication is in progress (its build held).
        engine.gate = CountDownLatch(1)
        val gate = engine.gate!!
        val building = CountDownLatch(1)
        val held = object : SnapshotSource by engine {
            override fun build(timeoutMs: Long): BuildResult {
                building.countDown()
                return engine.build(timeoutMs)
            }
        }
        coordinator.attach(held)
        engine.answers += old
        coordinator.requestPublish("resume")
        assertTrue(building.await(5, TimeUnit.SECONDS))
        // 3. The invalidation waits for it.
        val answer = Answer()
        coordinator.invalidate(1, "restart", answer::done)
        assertFalse(answer.latch.await(200, TimeUnit.MILLISECONDS))
        assertEquals(old, snapshot())
        gate.countDown()
        // 4–5. Deleted, then the "Open NextRep" render, then the answer.
        assertTrue(answer.latch.await(5, TimeUnit.SECONDS))
        assertEquals(true, answer.value)
        assertNull(snapshot())
        val deleted = trace.indexOf("X deleted; hold on")
        val rendered = trace.indexOfFirst { it.startsWith("X rendered") }
        assertTrue(trace.toString(), deleted in 0 until rendered)
        // 6. Only now may the operation run. 7. Publications meanwhile are held.
        repeat(3) { coordinator.requestPublish("arcRefresh") }
        settle()
        assertNull("the old Arc isn't published back during the operation", snapshot())
        assertTrue(trace.contains("P deferred: invalidation hold"))
        // 8. Success: the release publishes the new state.
        engine.gate = null
        engine.answers.clear()
        engine.answers += newer
        coordinator.release(1, "restart")
        settle()
        assertEquals(newer, snapshot())
        assertEquals(1, answer.count.get())
    }

    @Test
    fun aFailedOperationRepublishesTheUnchangedData() {
        coordinator.attach(engine)
        coordinator.invalidate(1, "restore") { }
        settle()
        assertNull(snapshot())
        // The operation failed; storage is unchanged; Dart's finally releases.
        engine.answers += old
        coordinator.release(1, "restore")
        settle()
        assertEquals(old, snapshot())
        assertEquals(0, coordinator.holdCount)
    }

    @Test
    fun aRenderThatThrowsAfterTheDeletionStillAnswersTrueOnceAndKeepsTheQueue() {
        coordinator.attach(engine)
        coordinator.requestPublish("launch")
        settle()
        renderFailure = IllegalStateException("DeadSystemException")
        val answer = Answer()
        coordinator.invalidate(1, "deleteArc", answer::done)
        assertTrue(answer.latch.await(5, TimeUnit.SECONDS))
        assertEquals("the deletion is established", true, answer.value)
        assertEquals(1, answer.count.get())
        assertNull(snapshot())
        assertEquals(1, coordinator.holdCount)
        assertTrue(trace.contains("X render not delivered: render IllegalStateException (0 of 0)"))
        // The thread survived: the next jobs run.
        renderFailure = null
        coordinator.release(1, "deleteArc")
        settle()
        assertEquals(0, coordinator.holdCount)
        assertTrue(snapshot() != null)
    }

    @Test
    fun anUndeliveredRenderAfterAPublicationIsTracedNotHidden() {
        coordinator.attach(engine)
        renderOutcome = RenderOutcome(2, 1, 1, "deliver TransactionTooLargeException")
        coordinator.requestPublish("launch")
        settle()
        assertEquals(old, snapshot())
        assertTrue(trace.any { it.startsWith("P published") })
        assertTrue(trace.contains("P render not delivered: deliver TransactionTooLargeException (1 of 2)"))
        renderFailure = IllegalArgumentException("bad views")
        engine.answers += newer
        coordinator.requestPublish("resume")
        settle()
        assertEquals("the file is written whatever the render did", newer, snapshot())
    }

    @Test
    fun anUnexpectedStorageErrorAnswersFalseAndTakesNoHold() {
        coordinator.attach(engine)
        coordinator.requestPublish("launch")
        settle()
        val throwing = object : FileOps by ops {
            override fun delete(file: File): Boolean = throw IllegalStateException("filesystem gone")
        }
        val c = WidgetCommandCoordinator(AtomicSnapshotStore(files, throwing), { RenderOutcome(1, 1, 0) }, jobs, { trace += it })
        val answer = Answer()
        c.invalidate(1, "cancelSetup", answer::done)
        assertTrue(answer.latch.await(5, TimeUnit.SECONDS))
        assertEquals(false, answer.value)
        assertEquals(1, answer.count.get())
        assertEquals(0, c.holdCount)
        assertEquals(old, snapshot())
        assertTrue(trace.contains("X failed: DELETE IllegalStateException"))
    }

    @Test
    fun aDeletionWithoutADurableDirectorySyncIsNotEstablished() {
        coordinator.attach(engine)
        coordinator.requestPublish("launch")
        settle()
        ops.failSync = true
        val answer = Answer()
        coordinator.invalidate(1, "restore", answer::done)
        assertTrue(answer.latch.await(5, TimeUnit.SECONDS))
        // The file is gone, but its removal isn't durable: refused, no hold.
        assertEquals(false, answer.value)
        assertNull(snapshot())
        assertEquals(0, coordinator.holdCount)
        assertTrue(trace.any { it.startsWith("X failed: DIRECTORY_SYNC") })
        // And every render from now on reads no file: "Open NextRep".
        assertTrue(trace.indexOfFirst { it.startsWith("X render") || it.startsWith("X rendered") } > trace.indexOfFirst { it.startsWith("X failed") })
    }

    @Test
    fun eachFilesystemStepOfAPublicationFailsSafely() {
        coordinator.attach(engine)
        engine.answers += old
        coordinator.requestPublish("launch")
        settle()
        for ((name, fail) in listOf<Pair<String, (FaultyOps) -> Unit>>(
            "before the rename" to { it.failWrite = true },
            "a partial write" to { it.partialWrite = true },
            "the rename" to { it.failRename = true },
        )) {
            val faulty = FaultyOps().also(fail)
            val c = WidgetCommandCoordinator(AtomicSnapshotStore(files, faulty), { RenderOutcome(1, 1, 0) }, jobs, { trace += it })
            c.attach(Engine().apply { answers += newer })
            c.requestPublish("resume")
            settle()
            assertEquals(name, old, snapshot())
            assertFalse(name, File(files.dir, AtomicSnapshotStore.TEMPORARY).exists())
        }
        // The directory sync after the rename: the new file is what renders read; reported failed.
        val syncFails = FaultyOps().apply { failSync = true }
        val c = WidgetCommandCoordinator(AtomicSnapshotStore(files, syncFails), { RenderOutcome(1, 1, 0) }, jobs, { trace += it })
        c.attach(Engine().apply { answers += newer })
        c.requestPublish("resume")
        settle()
        assertEquals(newer, snapshot())
        assertTrue(trace.any { it.startsWith("P failed: DIRECTORY_SYNC") })
    }

    @Test
    fun aBuildThatThrowsEndsOnlyItsJob() {
        coordinator.attach(engine)
        engine.failure = IllegalStateException("a build is never awaited on the main thread")
        coordinator.requestPublish("launch")
        settle()
        assertTrue(trace.contains("P failed: IllegalStateException"))
        assertNull(snapshot())
        engine.failure = null
        coordinator.requestPublish("resume")
        settle()
        assertEquals(old, snapshot())
    }

    @Test
    fun anAnswerThatCannotBeDeliveredLeavesTheHoldToDartsRelease() {
        coordinator.attach(engine)
        coordinator.invalidate(1, "restore") { throw IllegalStateException("engine gone") }
        settle()
        assertTrue(trace.contains("X answer failed: IllegalStateException"))
        assertEquals(1, coordinator.holdCount)
        // Dart timed out, refused the operation and released.
        coordinator.release(1, "restore")
        settle()
        assertEquals(0, coordinator.holdCount)
        assertEquals(old, snapshot())
    }

    @Test
    fun aTimedOutInvalidationThatCompletesLateIsReleasedAfterIt() {
        coordinator.attach(engine)
        engine.answers += old
        coordinator.requestPublish("launch")
        settle()
        // A publication's build is slow; the invalidation queues behind it.
        val gate = CountDownLatch(1)
        engine.gate = gate
        coordinator.requestPublish("resume")
        val answer = Answer()
        coordinator.invalidate(3, "restore", answer::done)
        // Dart's timeout fires first: it refuses the operation and releases.
        assertFalse(answer.latch.await(200, TimeUnit.MILLISECONDS))
        coordinator.release(3, "restore")
        // Then the build finishes; X runs late, then the release.
        engine.gate = null
        gate.countDown()
        settle()
        assertEquals(true, answer.value) // the late answer reaches nobody in Dart
        assertEquals("no hold is left behind", 0, coordinator.holdCount)
        val x = trace.indexOf("X deleted; hold on")
        val released = trace.indexOf("hold released (restore)")
        assertTrue(trace.toString(), x in 0 until released)
        // The release's publish restored the unchanged data.
        assertEquals(old, snapshot())
    }

    @Test
    fun overlappingHoldsDeferPublicationUntilTheLastIsReleased() {
        coordinator.attach(engine)
        coordinator.invalidate(1, "restore") { }
        coordinator.invalidate(2, "restart") { }
        settle()
        assertEquals(2, coordinator.holdCount)
        coordinator.requestPublish("arcRefresh")
        coordinator.release(1, "restore")
        settle()
        assertNull("one hold is still on", snapshot())
        coordinator.release(2, "restart")
        settle()
        assertEquals(old, snapshot())
        assertEquals(0, coordinator.holdCount)
    }

    @Test
    fun anEngineDetachDropsItsHoldsAndTheNextEnginePublishes() {
        coordinator.attach(engine)
        coordinator.invalidate(1, "restore") { }
        settle()
        coordinator.detach(engine)
        assertEquals(0, coordinator.holdCount)
        coordinator.requestPublish("pause")
        settle()
        assertNull(snapshot())
        val next = Engine().apply { answers += newer }
        coordinator.attach(next)
        coordinator.requestPublish("launch")
        settle()
        assertEquals(newer, snapshot())
        // A release from the old engine's run, arriving late, ends nothing new.
        coordinator.release(1, "restore")
        settle()
        assertEquals(0, coordinator.holdCount)
    }

    @Test
    fun aMarkerSurvivesEveryFailurePathUntilAPublishSucceeds() {
        files.dir.mkdirs()
        files.marker.writeText("{\"date\":\"2026-12-07\"}")
        coordinator.attach(engine)
        // Every build fails, the first invalidation's directory sync fails,
        // and the second one's render fails.
        engine.failure = IllegalStateException("io")
        ops.failSync = true
        coordinator.invalidate(1, "restore") { }
        settle()
        ops.failSync = false
        renderFailure = IllegalStateException("render")
        coordinator.invalidate(2, "restart") { }
        coordinator.requestPublish("launch")
        coordinator.release(2, "restart")
        coordinator.release(1, "restore")
        settle()
        assertEquals("every failure path leaves it", "{\"date\":\"2026-12-07\"}", files.marker.readText())
        assertFalse("never written by these jobs", ops.calls.any { it.startsWith("write") && it.contains(WidgetFiles.MARKER) })
        // 13E3 (M4): the first publish that succeeds recovers it, after its own publication.
        engine.failure = null
        renderFailure = null
        coordinator.requestPublish("resume")
        settle()
        assertFalse(files.marker.exists())
        assertTrue(trace.indexOf("P recovery: marker deleted") > trace.indexOfFirst { it.startsWith("P published") })
    }

    @Test
    fun aMarkerStaysWhenTheRecoveryPublishFails() {
        files.dir.mkdirs()
        files.marker.writeText("{\"date\":\"2026-12-07\"}")
        coordinator.attach(engine)
        engine.answers += "{" // a failed build
        coordinator.requestPublish("launch")
        settle()
        assertEquals("{\"date\":\"2026-12-07\"}", files.marker.readText())
        ops.failSync = true
        coordinator.requestPublish("resume")
        settle()
        assertTrue("a publish not proven durable recovers nothing", files.marker.exists())
    }

    @Test
    fun anIoErrorWhileReadingIsUnavailableNeverAnOldValue() {
        files.dir.mkdirs()
        files.snapshot.mkdirs() // a directory where the file should be: unreadable as a snapshot
        val reader = WidgetFileReader(files)
        assertTrue(reader.read() !is SnapshotRead.Valid)
        assertEquals(
            ArcWidgetState.UNAVAILABLE,
            ArcWidgetPresenter.present(reader.read(), reader.marker(), SnapshotFixture.GENERATED).state,
        )
    }
}
