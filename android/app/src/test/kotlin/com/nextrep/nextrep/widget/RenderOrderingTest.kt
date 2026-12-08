package com.nextrep.nextrep.widget

import com.nextrep.nextrep.widget.SnapshotFixture.DaySpec
import com.nextrep.nextrep.widget.SnapshotFixture.GENERATED
import com.nextrep.nextrep.widget.SnapshotFixture.activeDays
import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.nio.file.Files
import java.security.MessageDigest
import java.util.Collections
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CountDownLatch
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger

/**
 * A launcher host that reads the real files through [WidgetFileReader] and
 * the presenter, as the Android host does, and records every step. A test
 * can stall one render between its read and its delivery.
 */
internal class RecordingHost(private val files: WidgetFiles, ids: IntArray) : RenderHost {
    @Volatile
    var bound: IntArray = ids

    @Volatile
    var today = GENERATED

    /** The views each instance last received, as the launcher would hold them. */
    val shown = ConcurrentHashMap<Int, ArcWidgetContent>()
    val events: MutableList<String> = Collections.synchronizedList(mutableListOf())

    @Volatile
    var alarmSet = false

    /** Runs once, on the thread of the next read, after it has read the files. */
    @Volatile
    var stallAfterNextRead: (() -> Unit)? = null

    override fun boundIds(): IntArray = bound.copyOf()

    override fun content(): ArcWidgetContent {
        val reader = WidgetFileReader(files)
        val content = ArcWidgetPresenter.present(reader.read(), reader.marker(), today)
        events += "${who()} read ${label(content)}"
        stallAfterNextRead?.let {
            stallAfterNextRead = null
            it()
        }
        return content
    }

    override fun deliver(id: Int, content: ArcWidgetContent) {
        shown[id] = content
        events += "${who()} deliver $id ${label(content)}"
    }

    override fun scheduleMidnight() {
        alarmSet = true
        events += "${who()} alarm set"
    }

    override fun cancelMidnight() {
        alarmSet = false
        events += "${who()} alarm cancelled"
    }

    private fun who() = Thread.currentThread().name.replace(' ', '_')

    companion object {
        fun label(c: ArcWidgetContent) = "${c.state}:${c.detail ?: c.title}"
    }
}

/**
 * The render path as it was at the reviewed head (e002a62), for the
 * comparison tests: the same steps, with no lock between reading and
 * delivering, and `onDeleted` cancelling the alarm on its own.
 */
private class UnorderedRenderer(private val host: RenderHost) {
    fun renderAll() {
        val ids = host.boundIds()
        if (ids.isEmpty()) {
            host.cancelMidnight()
            return
        }
        val content = host.content()
        for (id in ids) host.deliver(id, content)
        host.scheduleMidnight()
    }

    fun instancesRemoved() {
        if (host.boundIds().isEmpty()) host.cancelMidnight()
    }
}

/**
 * Phase 13E2 review, F2: render ordering around publication, invalidation,
 * resizes, the midnight alarm, time-zone changes and instance removal,
 * with controlled latches. Each race runs against the [SerialRenderer] and,
 * where the review's concern applies, against the unordered path of the
 * reviewed head, which the same interleaving defeats.
 */
class RenderOrderingTest {
    private val root: File = Files.createTempDirectory("widget-ordering").toFile()
    private val files = WidgetFiles(root)
    private val host = RecordingHost(files, intArrayOf(11, 12))
    private val trace: MutableList<String> = Collections.synchronizedList(mutableListOf())
    private val serial = SerialRenderer(host) { trace += it }
    private val jobs: ExecutorService = Executors.newSingleThreadExecutor { Thread(it, "coordinator") }
    private val engine = QueueSource()
    private val coordinator = WidgetCommandCoordinator(
        store = AtomicSnapshotStore(files, SystemFileOps { }),
        render = { serial.renderAll(it) },
        executor = jobs,
        trace = { trace += it },
    )

    private val fourOfSix = SnapshotFixture.json()
    private val fiveOfSix = SnapshotFixture.json(days = activeDays().mapIndexed { i, (d, s) -> d to if (i == 0) DaySpec(done = 5) else s })

    /** An engine answering builds from a queue (the newest data last). */
    internal class QueueSource : SnapshotSource {
        val answers = java.util.concurrent.LinkedBlockingDeque<String>()
        override fun build(timeoutMs: Long): BuildResult = BuildResult.Built(answers.pollFirst() ?: SnapshotFixture.json())
    }

    @After
    fun cleanUp() {
        jobs.shutdownNow()
        root.deleteRecursively()
    }

    /** Waits for the queue, including the publish a release job enqueues. */
    private fun settle() = repeat(3) { jobs.submit { }.get(5, TimeUnit.SECONDS) }

    private fun publish(json: String) {
        engine.answers += json
        coordinator.requestPublish("arcRefresh")
        settle()
    }

    /** Starts [render] on its own thread ("provider"), stalled after its read until the returned latch opens. */
    private fun stalledRender(render: () -> Unit): Pair<CountDownLatch, Thread> {
        val read = CountDownLatch(1)
        val resume = CountDownLatch(1)
        host.stallAfterNextRead = {
            read.countDown()
            resume.await(5, TimeUnit.SECONDS)
        }
        val thread = Thread({ render() }, "provider").apply { start() }
        assertTrue("the provider render read the files", read.await(5, TimeUnit.SECONDS))
        return resume to thread
    }

    private fun shownEverywhere(): Set<String> = host.bound.map { RecordingHost.label(host.shown.getValue(it)) }.toSet()

    @Test
    fun anOldProviderRenderCannotOverwriteTheInvalidationRender() {
        coordinator.attach(engine)
        publish(fourOfSix)
        val (resume, provider) = stalledRender { serial.renderAll("update") }

        // The invalidation deletes the file while the provider's render,
        // which read the old one, hasn't delivered.
        val answered = CountDownLatch(1)
        coordinator.invalidate(1, "restore") { answered.countDown() }
        assertFalse("X waits for the render in progress", answered.await(300, TimeUnit.MILLISECONDS))
        assertFalse("the file is already gone", files.snapshot.exists())
        assertFalse(host.events.any { it.contains("UNAVAILABLE") })

        resume.countDown()
        provider.join(5000)
        assertTrue(answered.await(5, TimeUnit.SECONDS))
        assertEquals(setOf("UNAVAILABLE:Open NextRep"), shownEverywhere())
        // Event order: the old render delivered before X read.
        val oldDelivered = host.events.indexOfLast { it.startsWith("provider deliver") }
        val xRead = host.events.indexOfFirst { it.startsWith("coordinator read UNAVAILABLE") }
        assertTrue(host.events.joinToString("\n"), oldDelivered < xRead)
    }

    @Test
    fun theUnorderedPathOfTheReviewedHeadLosesThatRace() {
        coordinator.attach(engine)
        publish(fourOfSix)
        val legacy = UnorderedRenderer(host)
        val (resume, provider) = stalledRender { legacy.renderAll() }
        // The invalidation and its render finish while the old render is stalled…
        files.snapshot.delete()
        legacy.renderAll()
        assertEquals(setOf("UNAVAILABLE:Open NextRep"), shownEverywhere())
        // …and then the old render delivers the progress the file no longer has.
        resume.countDown()
        provider.join(5000)
        assertEquals(setOf("ACTIVE:4 of 6 habits today"), shownEverywhere())
        assertFalse(files.snapshot.exists())
    }

    @Test
    fun anOldProviderRenderCannotOverwriteANewerPublication() {
        coordinator.attach(engine)
        publish(fourOfSix)
        val (resume, provider) = stalledRender { serial.renderAll("update") }
        engine.answers += fiveOfSix
        coordinator.requestPublish("arcRefresh")
        // The publication's write needs no render lock; its render does.
        val written = System.nanoTime()
        while (!files.snapshot.readText().contains("\"habitsDone\":5") && System.nanoTime() - written < 5_000_000_000) Thread.sleep(5)
        assertFalse(host.events.any { it.contains("5 of 6") })
        resume.countDown()
        provider.join(5000)
        settle()
        assertEquals(setOf("ACTIVE:5 of 6 habits today"), shownEverywhere())
    }

    @Test
    fun aResizeCannotRestoreProgressAfterAnInvalidation() {
        coordinator.attach(engine)
        publish(fourOfSix)
        val (resume, provider) = stalledRender { serial.renderOne(12, "resize") }
        val answered = CountDownLatch(1)
        coordinator.invalidate(1, "deleteArc") { answered.countDown() }
        assertFalse(answered.await(300, TimeUnit.MILLISECONDS))
        resume.countDown()
        provider.join(5000)
        assertTrue(answered.await(5, TimeUnit.SECONDS))
        assertEquals(setOf("UNAVAILABLE:Open NextRep"), shownEverywhere())
        // A resize of an instance that isn't bound renders nothing.
        val before = host.events.size
        serial.renderOne(99, "resize")
        assertEquals(before, host.events.size)
    }

    @Test
    fun midnightAndTimeZoneRendersCannotOverwriteALaterPublication() {
        coordinator.attach(engine)
        var current = fourOfSix
        publish(current)
        for (reason in listOf("midnight", "timezone", "time")) {
            val next = if (current == fourOfSix) fiveOfSix else fourOfSix
            val (resume, provider) = stalledRender { serial.renderAll(reason) }
            engine.answers += next
            coordinator.requestPublish("arcRefresh")
            Thread.sleep(100) // the publication has written; its render waits
            resume.countDown()
            provider.join(5000)
            settle()
            val expected = if (next == fiveOfSix) "ACTIVE:5 of 6 habits today" else "ACTIVE:4 of 6 habits today"
            assertEquals(reason, setOf(expected), shownEverywhere())
            current = next
        }
    }

    @Test
    fun everyInstanceGetsTheSameRenderFromOneRead() {
        host.bound = intArrayOf(21, 22, 23)
        coordinator.attach(engine)
        publish(fourOfSix)
        val reads = host.events.count { it.startsWith("coordinator read") }
        assertEquals(1, reads)
        assertEquals(setOf("ACTIVE:4 of 6 habits today"), shownEverywhere())
        // Concurrent renders from several threads still leave one view everywhere.
        val pool = Executors.newFixedThreadPool(4)
        try {
            repeat(20) { i ->
                pool.submit { if (i % 2 == 0) serial.renderAll("update") else serial.renderOne(22, "resize") }
                if (i == 10) {
                    engine.answers += fiveOfSix
                    coordinator.requestPublish("arcRefresh")
                }
            }
            pool.shutdown()
            assertTrue(pool.awaitTermination(5, TimeUnit.SECONDS))
        } finally {
            pool.shutdownNow()
        }
        settle()
        serial.renderAll("update")
        assertEquals(setOf("ACTIVE:5 of 6 habits today"), shownEverywhere())
        // Within one render, every delivery carries what that render read:
        // no other render's read comes between them.
        var lastRead: String? = null
        for (event in host.events.toList()) {
            val (_, step, rest) = event.split(' ', limit = 3).let { Triple(it[0], it[1], it.getOrElse(2) { "" }) }
            when (step) {
                "read" -> lastRead = rest
                "deliver" -> assertEquals(event, lastRead, rest.substringAfter(' '))
            }
        }
    }

    @Test
    fun removingTheLastInstanceDuringARenderLeavesNoAlarm() {
        host.bound = intArrayOf(31)
        coordinator.attach(engine)
        publish(fourOfSix)
        assertTrue(host.alarmSet)
        // A render (the coordinator's, on its own thread) has seen instance 31…
        val (resume, provider) = stalledRender { serial.renderAll("P") }
        // …the user removes it: the system unbinds it, then onDeleted runs on
        // the main thread and has to wait for the render's lock.
        host.bound = intArrayOf()
        val removed = CountDownLatch(1)
        val main = Thread({
            serial.instancesRemoved("deleted")
            removed.countDown()
        }, "main").apply { start() }
        assertFalse("onDeleted waits for the render", removed.await(200, TimeUnit.MILLISECONDS))
        resume.countDown()
        provider.join(5000)
        main.join(5000)
        assertFalse("no alarm for an empty population: ${host.events}", host.alarmSet)
        // The render itself noticed: it cancelled after scheduling.
        assertTrue(trace.any { it.startsWith("alarm cancelled after render") })
    }

    @Test
    fun theUnorderedPathLeavesAnAlarmAfterTheLastInstanceIsRemoved() {
        host.bound = intArrayOf(31)
        val legacy = UnorderedRenderer(host)
        val (resume, provider) = stalledRender { legacy.renderAll() }
        host.bound = intArrayOf()
        legacy.instancesRemoved() // onDeleted runs at once: cancels
        resume.countDown() // the old render then schedules again
        provider.join(5000)
        assertTrue("the reviewed head's race leaves an alarm with no instance", host.alarmSet)
    }

    @Test
    fun reAddingAfterTheLastInstanceWasRemovedRendersAndArmsAgain() {
        host.bound = intArrayOf(41)
        coordinator.attach(engine)
        publish(fourOfSix)
        host.bound = intArrayOf()
        serial.instancesRemoved("deleted")
        assertFalse(host.alarmSet)
        serial.renderAll("update") // nothing bound: still no alarm
        assertFalse(host.alarmSet)
        host.bound = intArrayOf(42)
        serial.renderAll("update")
        assertTrue(host.alarmSet)
        assertEquals("ACTIVE:4 of 6 habits today", RecordingHost.label(host.shown.getValue(42)))
    }

    @Test
    fun aRenderThatThrowsIsReportedAndNeverEscapes() {
        val failing = object : RenderHost by host {
            override fun deliver(id: Int, content: ArcWidgetContent) {
                if (id == 11) throw IllegalStateException("TransactionTooLarge")
                host.deliver(id, content)
            }
        }
        coordinator.attach(engine)
        publish(fourOfSix)
        val outcome = SerialRenderer(failing).renderAll("update")
        assertEquals(2, outcome.instances)
        assertEquals(1, outcome.delivered)
        assertEquals(1, outcome.failed)
        assertFalse(outcome.ok)
        val broken = object : RenderHost by host {
            override fun boundIds(): IntArray = throw SecurityException("system server gone")
        }
        val none = SerialRenderer(broken).renderAll("update")
        assertFalse(none.ok)
        assertEquals("render SecurityException", none.error)
    }

    @Test
    fun rendersNeverWriteOrDeleteTheSnapshotOrTheMarker() {
        coordinator.attach(engine)
        publish(fourOfSix)
        files.marker.writeText("{\"date\":\"2026-12-07\"}")
        host.events.clear()
        fun digest() = files.dir.listFiles()!!.sortedBy { it.name }.map { it.name to sha(it.readBytes()) }
        val before = digest()
        val stamps = files.dir.listFiles()!!.associate { it.name to it.lastModified() }
        serial.renderAll("update")
        host.today = GENERATED.plusDays(1)
        serial.renderAll("midnight")
        host.today = GENERATED.minusDays(1)
        serial.renderAll("time")
        serial.renderOne(11, "resize")
        host.bound = intArrayOf()
        serial.instancesRemoved("deleted")
        assertEquals(before, digest())
        assertEquals(stamps, files.dir.listFiles()!!.associate { it.name to it.lastModified() })
        // The marker kept today uncertain (or the date stale) on every render.
        val reads = host.events.filter { it.split(' ')[1] == "read" }
        assertEquals(4, reads.size)
        assertTrue(reads.toString(), reads.all { it.contains(" read UNCERTAIN") || it.contains(" read STALE") })
    }

    private fun sha(bytes: ByteArray) = MessageDigest.getInstance("SHA-256").digest(bytes).joinToString("") { "%02x".format(it) }

    // Engine hand-over: detach while a build waits, and a reply after its timeout.

    @Test
    fun detachingTheEngineEndsAPendingBuildWithoutAWrite() {
        val waits = BuildWaits()
        val asked = CountDownLatch(1)
        val source = object : SnapshotSource {
            override fun build(timeoutMs: Long) = waits.await(timeoutMs) { asked.countDown() } // never replies
        }
        coordinator.attach(engine)
        publish(fourOfSix)
        val before = files.snapshot.readBytes()
        coordinator.attach(source)
        coordinator.requestPublish("resume")
        assertTrue(asked.await(5, TimeUnit.SECONDS))
        val start = System.nanoTime()
        coordinator.detach(source)
        waits.dispose()
        settle()
        assertTrue("released at once, not after the 10 s timeout", (System.nanoTime() - start) / 1_000_000 < 2_000)
        assertTrue(trace.contains("P skipped: engine not ready"))
        assertArrayEquals(before, files.snapshot.readBytes())
        // After dispose, a build is refused without asking.
        assertEquals(BuildResult.NotReady, waits.await(1_000) { error("asked after dispose") })
    }

    @Test
    fun aBuildReplyAfterItsTimeoutWritesNothingAndCompletesNoLaterBuild() {
        val waits = BuildWaits()
        val replies = Collections.synchronizedList(mutableListOf<(BuildResult) -> Unit>())
        val source = object : SnapshotSource {
            override fun build(timeoutMs: Long) = waits.await(timeoutMs) { replies += it }
        }
        val c = WidgetCommandCoordinator(
            store = AtomicSnapshotStore(files, SystemFileOps { }),
            render = { serial.renderAll(it) },
            executor = jobs,
            trace = { trace += it },
            buildTimeoutMs = 150,
        )
        c.attach(source)
        c.requestPublish("launch")
        settle()
        assertTrue(trace.contains("P failed: build timeout"))
        assertNull(files.snapshot.takeIf { it.exists() })
        // The late reply of that build reaches nobody.
        replies[0](BuildResult.Built(fourOfSix))
        settle()
        assertFalse(files.snapshot.exists())
        // The next build waits for its own reply; the old one, sent again, is ignored.
        val answering = Thread {
            while (replies.size < 2) Thread.sleep(5)
            replies[0](BuildResult.Built(fourOfSix))
            replies[1](BuildResult.Built(fiveOfSix))
        }.apply { start() }
        c.requestPublish("resume")
        settle()
        answering.join(5000)
        assertTrue(files.snapshot.readText().contains("\"habitsDone\":5"))
    }

    @Test
    fun aBuildWaitsOnlyForItsFirstReply() {
        val waits = BuildWaits()
        val result = waits.await(1_000) { reply ->
            reply(BuildResult.NotReady)
            reply(BuildResult.Built("ignored"))
        }
        assertEquals(BuildResult.NotReady, result)
        val counter = AtomicInteger()
        val timedOut = waits.await(50) { counter.incrementAndGet() }
        assertEquals(BuildResult.Failed("timeout"), timedOut)
        assertEquals(1, counter.get())
        val finished = AtomicBoolean(false)
        val t = Thread {
            waits.await(5_000) { }
            finished.set(true)
        }.apply { start() }
        Thread.sleep(100)
        waits.dispose()
        t.join(2_000)
        assertTrue(finished.get())
        assertNotEquals(0, counter.get())
    }
}
