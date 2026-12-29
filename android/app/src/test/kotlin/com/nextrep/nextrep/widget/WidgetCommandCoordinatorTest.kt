package com.nextrep.nextrep.widget

import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.nio.file.Files
import java.util.ArrayDeque
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/** Runs queued jobs only when the test says so: the coordinator's one thread, stepped. */
private class StepExecutor : java.util.concurrent.Executor {
    val queue = ArrayDeque<Runnable>()
    override fun execute(command: Runnable) {
        queue.add(command)
    }

    fun runOne() = queue.removeFirst().run()

    fun runAll() {
        while (queue.isNotEmpty()) runOne()
    }
}

/** An engine whose builds return queued answers, and can act while "building". */
private class FakeSource : SnapshotSource {
    val answers = ArrayDeque<BuildResult>()
    var duringBuild: () -> Unit = {}
    var builds = 0

    override fun build(timeoutMs: Long): BuildResult {
        builds += 1
        duringBuild()
        return answers.pollFirst() ?: BuildResult.Built(SnapshotFixture.json())
    }
}

/**
 * Phase 13E2, M1–M10 for P and X jobs: one job at a time in arrival order,
 * coalescing, holds that only their own release ends, failures that keep
 * the previous snapshot, and a marker never touched.
 */
class WidgetCommandCoordinatorTest {
    private val root: File = Files.createTempDirectory("widget-coordinator").toFile()
    private val files = WidgetFiles(root)
    private val ops = FaultyOps()
    private val executor = StepExecutor()
    private val trace = mutableListOf<String>()
    private var renders = 0
    private val coordinator = WidgetCommandCoordinator(
        store = AtomicSnapshotStore(files, ops),
        render = {
            renders += 1
            trace += "render"
            RenderOutcome(1, 1, 0)
        },
        executor = executor,
        trace = { trace += it },
    )
    private val engine = FakeSource()
    private val day1 = SnapshotFixture.json()
    private val day2 = SnapshotFixture.json(generated = SnapshotFixture.GENERATED.plusDays(1))

    @After
    fun cleanUp() {
        root.deleteRecursively()
    }

    /** The published snapshot: Dart's JSON, exactly as built. */
    private fun snapshot(): String? = if (files.snapshot.exists()) files.snapshot.readText() else null

    @Test
    fun publishBuildsChecksWritesThenRenders() {
        coordinator.attach(engine)
        coordinator.requestPublish("launch")
        assertNull("nothing runs on the caller's thread", snapshot())
        executor.runAll()
        assertEquals(day1, snapshot())
        assertEquals(1, renders)
        val order = trace.filter { it.startsWith("P ") || it == "render" }
        assertEquals("P queued (launch)", order[0])
        assertEquals("P start launch", order[1])
        assertTrue(order[2].startsWith("P published 2026-12-08"))
        assertEquals("render", order[3])
    }

    @Test
    fun requestsWhileQueuedCoalesceIntoOneJob() {
        coordinator.attach(engine)
        coordinator.requestPublish("launch")
        coordinator.requestPublish("arcResolution")
        coordinator.requestPublish("resume")
        assertEquals(1, executor.queue.size)
        executor.runAll()
        assertEquals(1, engine.builds)
        assertTrue(trace.contains("P start launch,arcResolution,resume"))
    }

    @Test
    fun aRequestDuringABuildGetsANewerJobThatWritesLast() {
        // M9: the slow build of older data can't overwrite the newer one.
        coordinator.attach(engine)
        engine.answers += BuildResult.Built(day1)
        engine.answers += BuildResult.Built(day2)
        engine.duringBuild = {
            engine.duringBuild = {}
            coordinator.requestPublish("arcRefresh") // a commit while the first build reads
        }
        coordinator.requestPublish("launch")
        executor.runAll()
        assertEquals(2, engine.builds)
        assertEquals(day2, snapshot())
        assertEquals(2, renders)
    }

    @Test
    fun noEngineOrNotReadyWritesNothing() {
        coordinator.requestPublish("midnight")
        executor.runAll()
        assertTrue(trace.contains("P skipped: no engine"))
        coordinator.attach(engine)
        engine.answers += BuildResult.NotReady
        coordinator.requestPublish("launch")
        executor.runAll()
        assertNull(snapshot())
        assertEquals(0, renders)
    }

    @Test
    fun failedBuildsInvalidJsonAndStoreFailuresKeepThePreviousSnapshot() {
        coordinator.attach(engine)
        engine.answers += BuildResult.Built(day1)
        coordinator.requestPublish("launch")
        executor.runAll()
        val rendersAfterFirst = renders

        engine.answers += BuildResult.Failed("timeout")
        engine.answers += BuildResult.Built("{\"format\":1")
        engine.answers += BuildResult.Built(SnapshotFixture.json(format = 2))
        repeat(3) {
            coordinator.requestPublish("resume")
            executor.runAll()
        }
        assertEquals(day1, snapshot())
        assertEquals(rendersAfterFirst, renders)
        assertTrue(trace.any { it.startsWith("P refused: malformed") })
        assertTrue(trace.any { it.startsWith("P refused: unsupported format") })

        for (fail in listOf<(FaultyOps) -> Unit>({ it.failWrite = true }, { it.partialWrite = true }, { it.failRename = true })) {
            val faulty = FaultyOps().also(fail)
            val c = WidgetCommandCoordinator(AtomicSnapshotStore(files, faulty), { renders += 1; RenderOutcome(1, 1, 0) }, executor)
            c.attach(FakeSource().apply { answers += BuildResult.Built(day2) })
            c.requestPublish("resume")
            executor.runAll()
            assertEquals(day1, snapshot())
            assertEquals(rendersAfterFirst, renders)
            assertFalse(File(files.dir, AtomicSnapshotStore.TEMPORARY).exists())
        }
    }

    @Test
    fun aFailedDirectorySyncRendersTheNewFileButIsReportedFailed() {
        coordinator.attach(engine)
        ops.failSync = true
        coordinator.requestPublish("launch")
        executor.runAll()
        assertEquals(day1, snapshot())
        assertEquals(1, renders)
        assertTrue(trace.any { it.startsWith("P failed: DIRECTORY_SYNC") })
        assertFalse(trace.any { it.startsWith("P published") })
    }

    @Test
    fun publishThenInvalidateLeavesNoSnapshotAndHoldsLaterPublishes() {
        coordinator.attach(engine)
        coordinator.requestPublish("launch")
        var done: Boolean? = null
        coordinator.invalidate(1, "restore") { done = it }
        executor.runAll()
        assertEquals(true, done)
        assertNull(snapshot())
        assertEquals(1, coordinator.holdCount)
        coordinator.requestPublish("arcResolution")
        executor.runAll()
        assertNull(snapshot())
        assertTrue(trace.contains("P deferred: invalidation hold"))
        coordinator.release(1, "restore")
        executor.runAll()
        assertEquals(day1, snapshot())
        assertEquals(0, coordinator.holdCount)
    }

    @Test
    fun invalidateThenAQueuedPublishIsDeferredUntilRelease() {
        coordinator.attach(engine)
        engine.answers += BuildResult.Built(day1)
        coordinator.requestPublish("launch")
        executor.runAll()
        coordinator.invalidate(1, "restart") { }
        coordinator.requestPublish("arcsChanged")
        executor.runAll()
        assertNull(snapshot())
        assertEquals(1, engine.builds)
        engine.answers += BuildResult.Built(day2)
        coordinator.release(1, "restart")
        executor.runAll()
        assertEquals(day2, snapshot())
        // The release's publish ran after X (FIFO), never before it.
        val x = trace.indexOf("X deleted; hold on")
        val released = trace.indexOf("hold released (restart)")
        val published = trace.indexOfLast { it.startsWith("P published") }
        assertTrue(x < released && released < published)
    }

    @Test
    fun releasingOneHoldNeverEndsAnother() {
        coordinator.attach(engine)
        coordinator.invalidate(1, "restore") { }
        coordinator.invalidate(2, "deleteArc") { }
        executor.runAll()
        assertEquals(2, coordinator.holdCount)
        coordinator.release(99, "unknown")
        coordinator.release(1, "restore")
        executor.runAll()
        assertEquals(1, coordinator.holdCount)
        assertNull(snapshot())
        assertTrue(trace.contains("release: no such hold (unknown)"))
        coordinator.release(2, "deleteArc")
        executor.runAll()
        assertEquals(day1, snapshot())
    }

    @Test
    fun aFailedInvalidationTakesNoHoldAndReportsFalse() {
        coordinator.attach(engine)
        coordinator.requestPublish("launch")
        executor.runAll()
        ops.failDelete = true
        var done: Boolean? = null
        coordinator.invalidate(1, "cancelSetup") { done = it }
        executor.runAll()
        assertEquals(false, done)
        assertEquals(0, coordinator.holdCount)
        assertEquals(day1, snapshot())
        // Dart releases after a failure (a timeout may still finish); harmless.
        coordinator.release(1, "cancelSetup")
        executor.runAll()
        assertEquals(0, coordinator.holdCount)
    }

    @Test
    fun aTimedOutInvalidationThatFinishesLaterIsReleasedByItsLateRelease() {
        coordinator.attach(engine)
        coordinator.invalidate(5, "restore") { }
        coordinator.release(5, "restore") // Dart gave up and released, before X ran
        executor.runAll()
        assertEquals(0, coordinator.holdCount)
        assertEquals(day1, snapshot())
    }

    @Test
    fun detachDropsTheEnginesHoldsAndLaterPublishesSkip() {
        coordinator.attach(engine)
        coordinator.invalidate(1, "restore") { }
        executor.runAll()
        coordinator.detach(engine)
        assertEquals(0, coordinator.holdCount)
        coordinator.requestPublish("midnight")
        executor.runAll()
        assertTrue(trace.contains("P skipped: no engine"))
        // An old engine's detach doesn't remove a newer one.
        val newer = FakeSource()
        coordinator.attach(newer)
        coordinator.detach(engine)
        coordinator.requestPublish("launch")
        executor.runAll()
        assertEquals(1, newer.builds)
    }

    /**
     * M4, M5, after Phase 13I-B: no job creates a marker, and an
     * invalidation never deletes one. A publish job that finds one (left
     * by a development build of the interactive widget) deletes it only
     * after publishing a snapshot built from storage in that job.
     */
    @Test
    fun onlyAPublicationFromStorageDeletesALeftoverMarker() {
        coordinator.attach(engine)
        coordinator.requestPublish("launch")
        coordinator.invalidate(1, "restore") { }
        coordinator.release(1, "restore")
        executor.runAll()
        assertFalse(files.marker.exists())
        files.marker.writeText("{\"date\":\"2026-12-07\"}")
        coordinator.invalidate(2, "restart") { }
        executor.runAll()
        assertEquals("an invalidation leaves it", "{\"date\":\"2026-12-07\"}", files.marker.readText())
        coordinator.release(2, "restart")
        executor.runAll()
        assertFalse("the release's publish removed it", files.marker.exists())
        val deletion = trace.indexOf("P recovery: marker deleted")
        assertTrue(deletion > trace.indexOfFirst { it.startsWith("P published") })
        assertTrue("rendered without it afterwards", trace.lastIndexOf("render") > deletion)
        assertEquals(day1, snapshot())
    }

    /** Whatever a leftover marker says, and however often a process starts: storage is only read, once per publish. */
    @Test
    fun aLeftoverMarkerOfAnyDateOrContentIsResolvedByOnePublicationAndNeverReplayed() {
        val leftovers = listOf(
            "{\"date\":\"2026-12-08\",\"jobId\":\"a1\",\"startedAt\":1765180812}",
            "{\"date\":\"2025-01-01\",\"jobId\":\"a1\",\"startedAt\":1735689600}",
            "{\"date\":\"2099-12-31\"}",
            "",
            "not json",
        )
        coordinator.attach(engine)
        for (text in leftovers) {
            files.dir.mkdirs()
            files.marker.writeText(text)
            File(files.dir, AtomicSnapshotStore.MARKER_TEMPORARY).writeText(text)
            val builds = engine.builds
            coordinator.requestPublish("launch")
            executor.runAll()
            assertEquals(text, builds + 1, engine.builds)
            assertEquals(listOf(WidgetFiles.SNAPSHOT), files.dir.list()!!.toList())
        }
        assertFalse(ops.calls.any { it.startsWith("write") && it.contains(WidgetFiles.MARKER) })
    }

    @Test
    fun aMarkerThatCannotBeDeletedStaysAndTheNextPublicationTriesAgain() {
        coordinator.attach(engine)
        files.dir.mkdirs()
        files.marker.writeText("{}")
        ops.failDelete = true
        coordinator.requestPublish("launch")
        executor.runAll()
        assertTrue(files.marker.exists())
        assertTrue(trace.contains("P recovery: marker not deleted (DELETE)"))
        ops.failDelete = false
        coordinator.requestPublish("resume")
        executor.runAll()
        assertFalse(files.marker.exists())
    }

    /** An interactive build's snapshot on disk: replaced as a whole, its token never carried on. */
    @Test
    fun aTokenizedSnapshotIsReplacedByOneWithoutAToken() {
        files.dir.mkdirs()
        files.snapshot.writeText(SnapshotFixture.json(renderToken = "AbCdEfGhIjKlMnOpQrSt-_"))
        coordinator.attach(engine)
        coordinator.requestPublish("launch")
        executor.runAll()
        assertEquals(day1, snapshot())
        assertNull(SnapshotFixture.valid(snapshot()!!).renderToken)
    }

    @Test
    fun aBuilderThatSetsATokenOrBlockedIsRefused() {
        coordinator.attach(engine)
        engine.answers += BuildResult.Built(SnapshotFixture.json(renderToken = "AbCdEfGhIjKlMnOpQrSt-_"))
        engine.answers += BuildResult.Built(SnapshotFixture.json(renderToken = "", blocked = "needsUpdate"))
        repeat(2) {
            coordinator.requestPublish("launch")
            executor.runAll()
        }
        assertNull(snapshot())
        assertEquals(2, trace.count { it == "P refused: token or blocked set by the builder" })
    }

    @Test
    fun onARealSingleThreadRequestsNeverBlockTheCaller() {
        val pool = Executors.newSingleThreadExecutor()
        try {
            val gate = CountDownLatch(1)
            val built = CountDownLatch(1)
            val slow = object : SnapshotSource {
                override fun build(timeoutMs: Long): BuildResult {
                    gate.await(5, TimeUnit.SECONDS)
                    built.countDown()
                    return BuildResult.Built(day1)
                }
            }
            val c = WidgetCommandCoordinator(AtomicSnapshotStore(files, SystemFileOps { }), { RenderOutcome(0, 0, 0) }, pool)
            c.attach(slow)
            val start = System.nanoTime()
            c.requestPublish("launch")
            c.requestPublish("resume")
            c.release(3, "none")
            val elapsedMs = (System.nanoTime() - start) / 1_000_000
            assertTrue("requests returned in ${elapsedMs}ms", elapsedMs < 500)
            gate.countDown()
            assertTrue(built.await(5, TimeUnit.SECONDS))
            pool.submit { }.get(5, TimeUnit.SECONDS)
            pool.submit { }.get(5, TimeUnit.SECONDS)
            assertEquals(day1, files.snapshot.readText())
        } finally {
            pool.shutdownNow()
        }
    }
}
