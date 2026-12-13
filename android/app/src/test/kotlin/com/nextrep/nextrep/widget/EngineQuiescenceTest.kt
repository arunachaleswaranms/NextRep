package com.nextrep.nextrep.widget

import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.nio.file.Files
import java.util.ArrayDeque
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference

/**
 * Phase 13E3 review, F3: engine termination and transaction quiescence.
 *
 * Production keeps one engine for the life of the process and never
 * destroys it (the boundary test below). If Flutter destroys it anyway,
 * the Dart isolate holding the database connection may still be inside
 * the command's transaction, and nothing the process can observe says when
 * that ends: so from that moment no job in the process recovers (publishes
 * over and deletes) a marker. A later process does. A command is never
 * reopened because its result was lost.
 *
 * The scenarios name the review's list (F3 1–9).
 */
class EngineQuiescenceTest {
    private val root: File = Files.createTempDirectory("widget-quiescence").toFile()
    private val files = WidgetFiles(root)
    private val ops = FaultyOps()
    private val steps = Steps()
    private val trace = mutableListOf<String>()
    private var dart = FakeDart()
    private var tokens = 0
    private lateinit var coordinator: WidgetCommandCoordinator
    private val env = object : CommandEnvironment {
        override fun ensureEngine(timeoutMs: Long): Boolean {
            coordinator.attach(dart)
            return true
        }

        override fun isBound(widgetId: Int) = widgetId == 41

        override fun newToken(): String = RenderTokens.encode(ByteArray(16) { (++tokens + it).toByte() })
    }

    init {
        coordinator = newProcess()
    }

    @After
    fun cleanUp() {
        root.deleteRecursively()
    }

    private class Steps : java.util.concurrent.Executor {
        val queue = ArrayDeque<Runnable>()
        override fun execute(command: Runnable) {
            queue.add(command)
        }

        fun runAll() {
            while (queue.isNotEmpty()) queue.removeFirst().run()
        }
    }

    /** A process: a coordinator over the same files. */
    private fun newProcess(executor: java.util.concurrent.Executor = steps) = WidgetCommandCoordinator(
        AtomicSnapshotStore(files, ops),
        { reason ->
            trace += "render $reason"
            RenderOutcome(1, 1, 0)
        },
        executor,
        trace = { trace += it },
        env = env,
    )

    private fun published(): ArcSnapshot = SnapshotFixture.valid(files.snapshot.readText())

    private fun launch(c: WidgetCommandCoordinator = coordinator) {
        c.attach(dart)
        c.requestPublish("launch")
        steps.runAll()
    }

    private fun tap(): WidgetCommand {
        val s = published()
        val water = s.days.first().water!!
        return WidgetCommand(41, s.sessionId!!, s.generatedOn, water.value, water.stamp!!, s.renderToken!!)
    }

    private fun run(command: WidgetCommand, c: WidgetCommandCoordinator = coordinator): CommandReport {
        val reports = mutableListOf<CommandReport>()
        assertTrue(c.enqueueCommand(command) { reports += it })
        steps.runAll()
        return reports.single()
    }

    /**
     * What WidgetChannel.dispose does, in its order: the coordinator stops
     * recovering, then the waiting command is released (here: its reply
     * becomes "engine gone").
     */
    private fun destroyEngineDuringTheCommand(commitFirst: Boolean) {
        val engine = dart
        engine.duringCommand = {
            if (commitFirst) {
                engine.value += 1
                engine.stamp += 60
                engine.commits += 1
            }
            coordinator.engineDestroyed(engine)
        }
        engine.replies += CommandReply.Lost("engine gone", engineGone = true)
    }

    /** The checks after a destroyed engine, in this process and the next. */
    private fun assertRecoveredOnlyByANewProcess(old: WidgetCommand, committed: Boolean) {
        assertTrue("the marker stays", files.marker.exists())
        assertFalse(coordinator.recoversMarkers)
        // (5) A new engine in the same process: its launch publishes (new
        // token) but the marker stays, so today stays uncertain.
        dart = FakeDart().also {
            it.value = dart.value
            it.stamp = dart.stamp
            it.commits = dart.commits
        }
        launch()
        assertTrue(files.marker.exists())
        assertTrue(trace.contains("P recovery withheld: quarantined"))
        // (6) A command finds the marker: refused, no recovery, no transaction.
        val transactions = dart.transactions.size
        assertEquals(CommandReport.refused("markerPresent"), run(tap()))
        assertEquals(CommandReport.refused("markerPresent"), run(old))
        assertTrue(files.marker.exists())
        assertEquals(transactions, dart.transactions.size)
        // A later process recovers it: storage published with a new token.
        val next = newProcess()
        launch(next)
        assertFalse(files.marker.exists())
        assertEquals(3 + (if (committed) 1 else 0), published().days.first().water!!.value)
        assertNotEquals(old.renderToken, published().renderToken)
        // Never reopened: the old token is refused there too.
        assertEquals(CommandReport.refused("tokenNotCurrent"), run(old, next))
        // The fresh token commits once.
        val before = dart.commits
        assertEquals(CommandOutcome.COMMITTED, run(tap(), next).outcome)
        assertEquals(before + 1, dart.commits)
    }

    @Test
    fun f3_1and2_destroyedBeforeOrDuringTheWritesOutcomeUnknownMarkerKeptUntilANewProcess() {
        launch()
        val old = tap()
        destroyEngineDuringTheCommand(commitFirst = false)
        val report = run(old)
        assertEquals(CommandReport(true, CommandOutcome.UNKNOWN, "engine gone"), report)
        assertTrue("no Dart calls after the engine went", dart.after.isEmpty())
        assertRecoveredOnlyByANewProcess(old, committed = false)
    }

    @Test
    fun f3_3_destroyedAfterCommitBeforeTheReplyTheGlassStandsOnceNeverRepeated() {
        launch()
        val old = tap()
        destroyEngineDuringTheCommand(commitFirst = true)
        assertEquals(CommandOutcome.UNKNOWN, run(old).outcome)
        assertEquals(1, dart.commits)
        assertRecoveredOnlyByANewProcess(old, committed = true)
        assertEquals(2, dart.commits) // that glass, and the fresh token's one
    }

    @Test
    fun f3_4_theDestroyCallbackWhileDartIsInTheTransactionOnRealWaits() {
        // A real coordinator thread waiting in BuildWaits; the "isolate"
        // is still in the transaction when the engine is destroyed, and
        // commits later. Nothing in this process deletes the marker.
        val thread = Executors.newSingleThreadExecutor()
        val waits = BuildWaits()
        val inTransaction = CountDownLatch(1)
        val lateReply = AtomicReference<(CommandReply) -> Unit>()
        val host = object : SnapshotSource by dart, CommandHost by dart {
            override fun runCommand(args: Map<String, Any>, softTimeoutMs: Long, onSoftTimeout: () -> Unit) =
                waits.command(softTimeoutMs, onSoftTimeout) {
                    lateReply.set(it)
                    inTransaction.countDown()
                }
        }
        val real = WidgetCommandCoordinator(
            AtomicSnapshotStore(files, ops),
            { RenderOutcome(1, 1, 0) },
            thread,
            trace = { synchronized(trace) { trace += it } },
            env = object : CommandEnvironment by env {
                override fun ensureEngine(timeoutMs: Long) = true
            },
            softTimeoutMs = 20,
        )
        try {
            real.attach(host)
            val published = CountDownLatch(1)
            thread.execute {} // warm
            real.requestPublish("launch")
            thread.execute { published.countDown() }
            assertTrue(published.await(5, TimeUnit.SECONDS))
            val reports = ArrayDeque<CommandReport>()
            val done = CountDownLatch(1)
            assertTrue(real.enqueueCommand(tap()) { synchronized(reports) { reports += it }; done.countDown() })
            assertTrue(inTransaction.await(5, TimeUnit.SECONDS))
            Thread.sleep(100) // past the soft deadline: still waiting (M3)
            assertEquals(1L, done.count)
            // A publish asked for while the command waits runs after it (6).
            real.requestPublish("arcRefresh")
            // WidgetChannel.dispose's order.
            real.engineDestroyed(host)
            waits.dispose()
            assertTrue(done.await(5, TimeUnit.SECONDS))
            assertEquals(CommandOutcome.UNKNOWN, reports.single().outcome)
            // The queued publish ran without an engine: nothing deleted.
            val drained = CountDownLatch(1)
            thread.execute { drained.countDown() }
            assertTrue(drained.await(5, TimeUnit.SECONDS))
            assertTrue(files.marker.exists())
            // The isolate commits later; its reply reaches nobody.
            lateReply.get()(CommandReply.Done(CommandOutcome.COMMITTED, "committed"))
            // A new engine in this process publishes; the marker stays.
            real.attach(dart)
            real.requestPublish("launch")
            val after = CountDownLatch(1)
            thread.execute { after.countDown() }
            assertTrue(after.await(5, TimeUnit.SECONDS))
            assertTrue(files.marker.exists())
            assertFalse(real.recoversMarkers)
        } finally {
            thread.shutdownNow()
        }
    }

    @Test
    fun f3_7_aChannelErrorOrMalformedReplyIsAReplyTheTransactionHadEnded() {
        assertEquals(CommandReply.Lost("unexpected reply"), WidgetChannel.parseCommand("nope"))
        assertEquals(CommandReply.Lost("unexpected outcome"), WidgetChannel.parseCommand(mapOf("outcome" to "x")))
        assertFalse((WidgetChannel.parseCommand(null) as CommandReply.Lost).engineGone)
        launch()
        val old = tap()
        dart.replies += CommandReply.Lost("unexpected reply")
        assertEquals(CommandOutcome.UNKNOWN, run(old).outcome)
        assertTrue(coordinator.recoversMarkers)
        // Recovered by a later job of this process; the token never reopens.
        assertEquals(CommandReport.refused("markerPresent"), run(old))
        assertFalse(files.marker.exists())
        assertEquals(CommandReport.refused("tokenNotCurrent"), run(old))
        assertEquals(1, dart.transactions.size)
    }

    @Test
    fun f3_8_aLateReplyAfterTheSoftDeadlineIsAwaitedAndCounts() {
        launch()
        dart.softDeadline = true
        val report = run(tap())
        assertEquals(CommandOutcome.COMMITTED, report.outcome)
        assertTrue(report.markerDeleted)
        assertTrue(coordinator.recoversMarkers)
    }

    @Test
    fun f3_9_aBuildExceptionAfterTheReplyKeepsTheMarkerAndALaterJobRecoversIt() {
        launch()
        val old = tap()
        dart.buildThrows = 1 // the publish after the transaction
        val report = run(old)
        assertEquals("jobError", report.reason)
        assertTrue(files.marker.exists())
        assertEquals(1, dart.commits)
        // Dart had replied: this process may recover it.
        coordinator.requestPublish("resume")
        steps.runAll()
        assertFalse(files.marker.exists())
        assertEquals(4, published().days.first().water!!.value)
        assertEquals(CommandReport.refused("tokenNotCurrent"), run(old))
        assertEquals(1, dart.commits)
    }

    @Test
    fun f3_9_aRenderExceptionDuringTheWaitNeverEndsIt() {
        val waits = BuildWaits()
        val reply = AtomicReference<(CommandReply) -> Unit>()
        val pool = Executors.newSingleThreadExecutor()
        try {
            val soft = CountDownLatch(1)
            val job = pool.submit<CommandReply> {
                waits.command(10, {
                    soft.countDown()
                    throw IllegalStateException("render")
                }) { reply.set(it) }
            }
            assertTrue(soft.await(5, TimeUnit.SECONDS))
            Thread.sleep(100)
            assertFalse("still waiting for the transaction", job.isDone)
            reply.get()(CommandReply.Done(CommandOutcome.COMMITTED, "committed"))
            assertEquals(CommandReply.Done(CommandOutcome.COMMITTED, "committed"), job.get(5, TimeUnit.SECONDS))
        } finally {
            pool.shutdownNow()
        }
    }

    @Test
    fun anInterruptDoesNotEndACommandsWait() {
        val waits = BuildWaits()
        val reply = AtomicReference<(CommandReply) -> Unit>()
        val asked = CountDownLatch(1)
        val result = AtomicReference<CommandReply>()
        val interrupted = AtomicReference<Boolean>()
        val t = Thread {
            result.set(
                waits.command(10, {}) {
                    reply.set(it)
                    asked.countDown()
                },
            )
            interrupted.set(Thread.currentThread().isInterrupted)
        }
        t.start()
        assertTrue(asked.await(5, TimeUnit.SECONDS))
        Thread.sleep(50)
        t.interrupt()
        Thread.sleep(100)
        assertTrue("still waiting", t.isAlive)
        reply.get()(CommandReply.Done(CommandOutcome.REFUSED, "staleRender"))
        t.join(5_000)
        assertEquals(CommandReply.Done(CommandOutcome.REFUSED, "staleRender"), result.get())
        assertTrue("the interrupt is restored", interrupted.get())
    }

    @Test
    fun disposalReleasesAWaitingCommandAsEngineGone() {
        val waits = BuildWaits()
        val asked = CountDownLatch(1)
        val pool = Executors.newSingleThreadExecutor()
        try {
            val job = pool.submit<CommandReply> { waits.command(10, {}) { asked.countDown() } }
            assertTrue(asked.await(5, TimeUnit.SECONDS))
            waits.dispose()
            assertEquals(CommandReply.Lost("engine gone", engineGone = true), job.get(5, TimeUnit.SECONDS))
        } finally {
            pool.shutdownNow()
        }
    }

    /**
     * The boundary: NextRep's engine lives as long as its process. It is
     * cached, never destroyed with an activity, never destroyed by NextRep
     * and never one of a group; the only reaction to Flutter destroying it
     * quarantines recovery before releasing the waiting command.
     */
    @Test
    fun theEngineIsNeverDestroyedByNextRepAndDisposalQuarantinesFirst() {
        val main = File("src/main/kotlin/com/nextrep/nextrep")
        val sources = main.walkTopDown().filter { it.extension == "kt" }.associate { it.relativeTo(main).path to it.readText() }
        assertTrue(sources.size > 10)
        for ((path, text) in sources) {
            val code = text.lines().filterNot { it.trimStart().startsWith("*") || it.trimStart().startsWith("//") }.joinToString("\n")
            assertFalse("$path destroys an engine", Regex("""\.destroy\(\)""").containsMatchIn(code))
            assertFalse("$path uses an engine group", code.contains("FlutterEngineGroup"))
            assertFalse("$path detaches from the cache", Regex("""FlutterEngineCache[\s\S]{0,40}\.clear\(""").containsMatchIn(code))
        }
        assertTrue(sources.getValue("MainActivity.kt").contains("override fun shouldDestroyEngineWithHost(): Boolean = false"))
        assertTrue(sources.getValue("MainActivity.kt").contains("NextRepEngine.obtainForActivity"))
        val engine = sources.getValue("NextRepEngine.kt")
        assertEquals(1, Regex("""FlutterEngine\(app\)""").findAll(engine).count())
        val dispose = sources.getValue("widget/WidgetChannel.kt").substringAfter("fun dispose() {").substringBefore("}")
        val quarantine = dispose.indexOf("coordinator.engineDestroyed(this)")
        val release = dispose.indexOf("waits.dispose()")
        assertTrue("quarantine before the release", quarantine in 0 until release)
        assertFalse(dispose.contains("coordinator.detach("))
    }
}
