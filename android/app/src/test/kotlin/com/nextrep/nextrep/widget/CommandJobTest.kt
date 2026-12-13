package com.nextrep.nextrep.widget

import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.nio.file.Files
import java.time.LocalDate
import java.util.ArrayDeque

/**
 * Stands in for the engine doing NextRep's work: storage is one Water row
 * of today's date, the snapshot is built from it, and a command runs the
 * canonical checks (H7, H8: the session, the date, the render version)
 * and increments it once, as `HabitTrackingService.perform` does.
 */
internal class FakeDart : SnapshotSource, CommandHost {
    var sessionId = 7L
    var today: LocalDate = SnapshotFixture.GENERATED
    var value = 3
    var stamp = 1_765_180_800L
    var host = HostStatus.READY
    val replies = ArrayDeque<CommandReply>()
    val builds = ArrayDeque<BuildResult>()
    var commits = 0
    val transactions = mutableListOf<Map<String, Any>>()
    val after = mutableListOf<String>()
    var duringCommand: () -> Unit = {}
    var softDeadline = false
    var buildThrows = 0

    /** Seconds between writes; 0 for writes in the same second (W35 V1). */
    var stampStep = 60L

    override fun build(timeoutMs: Long): BuildResult {
        if (buildThrows > 0) {
            buildThrows--
            throw IllegalStateException("build")
        }
        return builtFromStorage()
    }

    private fun builtFromStorage(): BuildResult = builds.pollFirst()
        ?: BuildResult.Built(SnapshotFixture.json(generated = today, sessionId = sessionId, waterValue = value, waterStamp = stamp))

    override fun awaitHost(timeoutMs: Long) = host

    override fun runCommand(args: Map<String, Any>, softTimeoutMs: Long, onSoftTimeout: () -> Unit): CommandReply {
        transactions += args
        duringCommand()
        if (softDeadline) onSoftTimeout()
        replies.pollFirst()?.let { return it }
        if (args["sessionId"] != sessionId) return CommandReply.Done(CommandOutcome.REFUSED, "arcCompleted")
        if (args["date"] != today.toString()) return CommandReply.Done(CommandOutcome.REFUSED, "staleDay")
        if (args["value"] != value || args["stamp"] != stamp) return CommandReply.Done(CommandOutcome.REFUSED, "staleRender")
        if (value >= 8) return CommandReply.Done(CommandOutcome.REFUSED, "goalReached")
        value += 1
        stamp += stampStep
        commits += 1
        return CommandReply.Done(CommandOutcome.COMMITTED, "committed")
    }

    override fun afterCommand(outcome: String) {
        after += outcome
    }
}

/**
 * Phase 13E3: C jobs on the coordinator (ANDROID_WIDGET_SPEC H5, H10, O1–O6,
 * M3–M7, C1–C8, D1–D4, § 6.5). One render token opens at most one
 * transaction, however many deliveries arrive; the marker, written before
 * the transaction, consumes it; only a publish rebuilt from storage, with
 * a new token, removes the marker.
 */
class CommandJobTest {
    private val root: File = Files.createTempDirectory("widget-commands").toFile()
    private val files = WidgetFiles(root)
    private val ops = FaultyOps()
    private val executor = Steps()
    private val trace = mutableListOf<String>()
    private val dart = FakeDart()
    private val bound = mutableSetOf(41, 42)
    private var engineAvailable = true
    private var tokens = 0
    private lateinit var coordinator: WidgetCommandCoordinator
    private val env = object : CommandEnvironment {
        override fun ensureEngine(timeoutMs: Long): Boolean {
            if (engineAvailable) coordinator.attach(dart)
            return engineAvailable
        }

        override fun isBound(widgetId: Int) = widgetId in bound

        override fun newToken(): String = RenderTokens.encode(ByteArray(16) { (++tokens + it).toByte() })
    }

    init {
        coordinator = WidgetCommandCoordinator(
            store = AtomicSnapshotStore(files, ops),
            render = {
                trace += "render $it"
                RenderOutcome(1, 1, 0)
            },
            executor = executor,
            trace = { trace += it },
            env = env,
        )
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

    private fun published(): ArcSnapshot = SnapshotFixture.valid(files.snapshot.readText())

    /** The app's launch: the engine attaches and publishes. */
    private fun launch() {
        coordinator.attach(dart)
        coordinator.requestPublish("launch")
        executor.runAll()
    }

    /** The "+1" of the render now on screen, as its PendingIntent carries it. */
    private fun tapOfCurrentRender(widgetId: Int = 41): WidgetCommand {
        val s = published()
        val water = s.days.first().water!!
        return WidgetCommand(widgetId, s.sessionId!!, s.generatedOn, water.value, water.stamp!!, s.renderToken!!)
    }

    private fun send(command: WidgetCommand): MutableList<CommandReport> {
        val reports = mutableListOf<CommandReport>()
        assertTrue(coordinator.enqueueCommand(command) { reports += it })
        return reports
    }

    private fun run(command: WidgetCommand): CommandReport {
        val reports = send(command)
        executor.runAll()
        assertEquals("exactly one report", 1, reports.size)
        return reports.single()
    }

    @Test
    fun aTapOnTheCurrentRenderCommitsOneGlassThenPublishesStorageWithANewToken() {
        launch()
        val tap = tapOfCurrentRender()
        val report = run(tap)
        assertEquals(CommandReport(true, CommandOutcome.COMMITTED, "committed", published = true, markerDeleted = true), report)
        assertEquals(1, dart.commits)
        assertEquals(4, published().days.first().water!!.value)
        assertNotEquals(tap.renderToken, published().renderToken)
        assertFalse(files.marker.exists())
        assertEquals(listOf("committed"), dart.after)
        assertNull(coordinator.water.notice)
        // H10's order: marker, transaction, publish, marker deleted, Dart's after-steps.
        val order = trace.filter { it.startsWith("C marker written") || it.startsWith("C transaction") || it.startsWith("C published") }
        assertEquals(3, order.size)
        assertTrue(order[0].startsWith("C marker written") && order[1].startsWith("C transaction") && order[2].startsWith("C published"))
        assertTrue(order[2].endsWith("token new"))
    }

    @Test
    fun theSameTokenSentAgainIsRefusedBeforeAnyMarker() {
        launch()
        val tap = tapOfCurrentRender()
        run(tap)
        val again = run(tap)
        assertEquals(CommandReport.refused("tokenNotCurrent"), again)
        assertEquals(1, dart.commits)
        assertEquals(1, dart.transactions.size)
    }

    @Test
    fun eightDeliveriesOfOneRenderCommitAtMostOneGlass() {
        launch()
        val tap = tapOfCurrentRender()
        val reports = mutableListOf<CommandReport>()
        repeat(WidgetCommandCoordinator.MAX_QUEUED_COMMANDS) {
            assertTrue(coordinator.enqueueCommand(tap.copy(widgetId = if (it % 2 == 0) 41 else 42)) { r -> reports += r })
        }
        assertFalse("beyond the bound: dropped at receipt", coordinator.enqueueCommand(tap) { reports += it })
        executor.runAll()
        assertEquals(8, reports.size)
        assertEquals(1, dart.commits)
        assertEquals(1, reports.count { it.outcome == CommandOutcome.COMMITTED })
        assertEquals(7, reports.count { it == CommandReport.refused("tokenNotCurrent") })
    }

    @Test
    fun aTapOnTheNextRenderLogsOneMoreGlass() {
        launch()
        run(tapOfCurrentRender())
        run(tapOfCurrentRender())
        assertEquals(2, dart.commits)
        assertEquals(5, published().days.first().water!!.value)
    }

    @Test
    fun anyMarkerBlocksTheCommandWhichRecoversItAndIsRefused() {
        launch()
        val tap = tapOfCurrentRender()
        files.marker.writeText("{\"date\":\"2026-11-30\",\"jobId\":\"0\",\"startedAt\":0}")
        val report = run(tap)
        assertEquals(CommandReport.refused("markerPresent"), report)
        assertTrue("no transaction (M7)", dart.transactions.isEmpty())
        assertFalse("recovered (M4)", files.marker.exists())
        assertNotEquals("recovery rotates the token", tap.renderToken, published().renderToken)
        assertEquals("reminders reconciled (C5)", listOf("unknown"), dart.after)
        assertEquals("the old token stays refused", CommandReport.refused("tokenNotCurrent"), run(tap))
        assertEquals(0, dart.commits)
    }

    @Test
    fun anUnreadableMarkerStateIsTreatedAsAMarker() {
        launch()
        files.marker.mkdirs() // something named command.json that isn't a file
        val report = run(tapOfCurrentRender())
        assertEquals("markerPresent", report.reason)
        assertTrue(dart.transactions.isEmpty())
    }

    @Test
    fun anUnboundInstanceIsRefusedWithoutConsumingTheToken() {
        launch()
        val tap = tapOfCurrentRender(widgetId = 99)
        assertEquals(CommandReport.refused("widgetNotBound"), run(tap))
        assertFalse(files.marker.exists())
        assertEquals(tap.renderToken, published().renderToken)
        assertEquals(CommandOutcome.COMMITTED, run(tap.copy(widgetId = 41)).outcome)
    }

    @Test
    fun anInstanceRemovedWhileTheEngineStartsIsRefusedBeforeTheMarker() {
        launch()
        val tap = tapOfCurrentRender()
        lateinit var c: WidgetCommandCoordinator
        val removing = object : CommandEnvironment by env {
            override fun ensureEngine(timeoutMs: Long): Boolean {
                bound -= 41 // removed while the engine starts
                c.attach(dart)
                return true
            }
        }
        c = WidgetCommandCoordinator(AtomicSnapshotStore(files, ops), { RenderOutcome(0, 0, 0) }, executor, env = removing)
        val reports = mutableListOf<CommandReport>()
        c.enqueueCommand(tap) { reports += it }
        executor.runAll()
        assertEquals(CommandReport.refused("widgetNotBound"), reports.single())
        assertFalse(files.marker.exists())
    }

    @Test
    fun d1AnotherDateWithTheCurrentTokenIsRefusedAndTheTokenStaysUsable() {
        launch()
        val tap = tapOfCurrentRender()
        for (date in listOf(tap.date.plusDays(1), tap.date.minusDays(1))) {
            assertEquals(CommandReport.refused("notGenerationDate"), run(tap.copy(date = date)))
            assertFalse(files.marker.exists())
        }
        assertEquals(CommandOutcome.COMMITTED, run(tap).outcome)
        assertEquals(1, dart.commits)
    }

    @Test
    fun d2ASnapshotOfAnotherDayConsumesTheTokenAndIsRefusedInTheTransaction() {
        launch()
        val tap = tapOfCurrentRender()
        dart.today = tap.date.plusDays(1) // midnight passed with no publish
        val report = run(tap)
        assertEquals(CommandReport(true, CommandOutcome.REFUSED, "staleDay", published = true, markerDeleted = true), report)
        assertEquals(0, dart.commits)
        assertEquals("the recovery publish is the new day's", dart.today, published().generatedOn)
        assertEquals(CommandReport.refused("tokenNotCurrent"), run(tap))
    }

    @Test
    fun d2PrimeAHeldTokenOfAnEarlierDayAfterTheNewDaysPublishIsRefused() {
        launch()
        val held = tapOfCurrentRender()
        dart.today = held.date.plusDays(1)
        coordinator.requestPublish("midnight")
        executor.runAll()
        assertEquals(CommandReport.refused("tokenNotCurrent"), run(held))
        assertTrue(dart.transactions.isEmpty())
    }

    @Test
    fun aRenderVersionChangedByTodayIsRefusedAfterTheMarkerWithNoClaim() {
        launch()
        val tap = tapOfCurrentRender()
        dart.value += 1 // a Today "+" after the render, with no publish yet
        dart.stamp += 30
        val report = run(tap)
        assertEquals(CommandOutcome.REFUSED, report.outcome)
        assertEquals("staleRender", report.reason)
        assertTrue(report.markerWritten && report.markerDeleted)
        assertEquals(4, published().days.first().water!!.value)
        assertNull("no notice for a stale render (C4)", coordinator.water.notice)
    }

    @Test
    fun extrasThatArentTheRendersAreRefusedBeforeTheMarker() {
        launch()
        val tap = tapOfCurrentRender()
        for (bad in listOf(tap.copy(sessionId = 8), tap.copy(value = 2), tap.copy(stamp = tap.stamp - 1))) {
            assertEquals(CommandReport.refused("renderMismatch"), run(bad))
        }
        assertTrue(dart.transactions.isEmpty())
        assertEquals(CommandOutcome.COMMITTED, run(tap).outcome)
    }

    @Test
    fun noEngineIsAFailureBeforeTheMarkerAndTheTokenStaysUsable() {
        launch()
        val tap = tapOfCurrentRender()
        engineAvailable = false
        assertEquals(CommandReport.refused("engineUnavailable"), run(tap))
        assertEquals(WaterNotice.FAILED, coordinator.water.notice)
        assertFalse(files.marker.exists())
        engineAvailable = true
        dart.host = HostStatus.UNAVAILABLE
        assertEquals(CommandReport.refused("engineUnavailable"), run(tap))
        dart.host = HostStatus.READY
        assertEquals(CommandOutcome.COMMITTED, run(tap).outcome)
        assertNull("the new state replaces the notice", coordinator.water.notice)
    }

    @Test
    fun h9NeedsUpdateWithdrawsTheSnapshotAndRefusesWithNoMarker() {
        launch()
        val tap = tapOfCurrentRender()
        dart.host = HostStatus.NEEDS_UPDATE
        assertEquals(CommandReport.refused("needsUpdate"), run(tap))
        val withdrawn = published()
        assertTrue(withdrawn.needsUpdate)
        assertEquals("", withdrawn.renderToken)
        assertFalse(files.marker.exists())
        assertTrue(dart.transactions.isEmpty())
        // Persisted: every later command is refused before the engine.
        assertEquals(CommandReport.refused("needsUpdate"), run(tap))
        // The app's normal launch publishes normally, with a new token.
        dart.host = HostStatus.READY
        launch()
        assertFalse(published().needsUpdate)
        assertTrue(RenderTokens.PATTERN.matches(published().renderToken!!))
    }

    @Test
    fun aFailedMarkerWriteRefusesBeforeTheTransaction() {
        launch()
        val tap = tapOfCurrentRender()
        ops.failWriteOf = WidgetFiles.MARKER
        assertEquals(CommandReport.refused("markerWriteFailed"), run(tap))
        assertTrue(dart.transactions.isEmpty())
        assertFalse(files.marker.exists())
        assertEquals(WaterNotice.FAILED, coordinator.water.notice)
    }

    @Test
    fun aMarkerNotProvenDurableIsNeverFollowedByATransactionAndIsRecovered() {
        launch()
        val tap = tapOfCurrentRender()
        ops.failSyncAfterRenameTo = WidgetFiles.MARKER
        assertEquals(CommandReport.refused("markerWriteFailed"), run(tap))
        assertTrue(dart.transactions.isEmpty())
        assertFalse("recovered after a new publish", files.marker.exists())
        assertNotEquals(tap.renderToken, published().renderToken)
    }

    @Test
    fun o2AFailureBeforeTheFirstWriteRepublishesAndSaysCouldntLog() {
        launch()
        dart.replies += CommandReply.Done(CommandOutcome.FAILED_BEFORE_WRITE, "persistence")
        val report = run(tapOfCurrentRender())
        assertEquals(CommandReport(true, CommandOutcome.FAILED_BEFORE_WRITE, "persistence", true, true), report)
        assertEquals(WaterNotice.FAILED, coordinator.water.notice)
        assertEquals(listOf("failedBeforeWrite"), dart.after)
        assertEquals(3, published().days.first().water!!.value)
    }

    @Test
    fun aNoticeEndsWhenTheUserOpensNextRepEvenWithTheTokenKept() {
        launch()
        dart.replies += CommandReply.Done(CommandOutcome.FAILED_BEFORE_WRITE, "persistence")
        run(tapOfCurrentRender())
        assertEquals(WaterNotice.FAILED, coordinator.water.notice)
        val token = published().renderToken
        // Leaving the app, Arc refreshes, midnight with the same day: the version is unchanged, the
        // token kept and the notice stands (no "+1" beside "Couldn't log", C4).
        for (reason in listOf("pause", "arcRefresh")) {
            coordinator.requestPublish(reason)
            executor.runAll()
            assertEquals(token, published().renderToken)
            assertEquals(reason, WaterNotice.FAILED, coordinator.water.notice)
        }
        // Opening NextRep, as the notice asks: the stored value with the same, unconsumed token.
        coordinator.requestPublish("resume")
        executor.runAll()
        assertEquals(token, published().renderToken)
        assertNull(coordinator.water.notice)
        assertEquals(CommandOutcome.COMMITTED, run(tapOfCurrentRender()).outcome)

        // The same for a marker that couldn't be written, and for the app's launch.
        ops.failWriteOf = WidgetFiles.MARKER
        assertEquals(CommandReport.refused("markerWriteFailed"), run(tapOfCurrentRender()))
        assertEquals(WaterNotice.FAILED, coordinator.water.notice)
        ops.failWriteOf = null
        coordinator.requestPublish("launch")
        executor.runAll()
        assertNull(coordinator.water.notice)
    }

    @Test
    fun o4ACommitWhosePublishFailsKeepsTheMarkerAndSaysGlassLogged() {
        launch()
        dart.duringCommand = { dart.builds += BuildResult.Failed("io") }
        val report = run(tapOfCurrentRender())
        assertEquals(CommandReport(true, CommandOutcome.COMMITTED, "committed", published = false, markerDeleted = false), report)
        assertTrue(files.marker.exists())
        assertEquals(WaterNotice.LOGGED_NOT_REFRESHED, coordinator.water.notice)
        // The next job (any trigger) publishes storage with a new token and deletes it.
        coordinator.requestPublish("resume")
        executor.runAll()
        assertFalse(files.marker.exists())
        assertEquals(4, published().days.first().water!!.value)
        assertNull(coordinator.water.notice)
        assertEquals(1, dart.commits)
    }

    @Test
    fun o6AnUnknownOutcomeIsNeverRepeatedAndShowsTheStoredValue() {
        launch()
        val tap = tapOfCurrentRender()
        dart.replies += CommandReply.Done(CommandOutcome.UNKNOWN, "persistence")
        val report = run(tap)
        assertEquals(CommandOutcome.UNKNOWN, report.outcome)
        assertTrue(report.published && report.markerDeleted)
        assertNull("no claim either way", coordinator.water.notice)
        assertEquals(listOf("unknown"), dart.after)
        assertEquals(1, dart.transactions.size)
        assertEquals(CommandReport.refused("tokenNotCurrent"), run(tap))
        assertEquals(1, dart.transactions.size)
    }

    @Test
    fun anUnexplainedReplyLeavesTheMarkerForALaterRecoveryInThisProcess() {
        // F3 (7): Dart replied (an error), so its handler had ended the
        // transaction: a later job here may recover it.
        launch()
        val tap = tapOfCurrentRender()
        dart.replies += CommandReply.Lost("dart error")
        val report = run(tap)
        assertEquals(CommandReport(true, CommandOutcome.UNKNOWN, "dart error"), report)
        assertTrue(files.marker.exists())
        assertTrue(coordinator.recoversMarkers)
        assertTrue("no Dart calls after an unexplained reply", dart.after.isEmpty())
        // A later delivery of any token finds the marker: recovery, refusal, no transaction.
        assertEquals("markerPresent", run(tap).reason)
        assertFalse(files.marker.exists())
        assertEquals(1, dart.transactions.size)
    }

    @Test
    fun anotherProcessRecoversADeadProcesssMarkerOnItsLaunch() {
        launch()
        val tap = tapOfCurrentRender()
        dart.replies += CommandReply.Lost("engine gone", engineGone = true)
        run(tap)
        assertTrue(files.marker.exists())
        // A new process: a new coordinator over the same files.
        val next = WidgetCommandCoordinator(AtomicSnapshotStore(files, ops), { RenderOutcome(0, 0, 0) }, executor, env = env)
        next.attach(dart)
        next.requestPublish("launch")
        executor.runAll()
        assertFalse(files.marker.exists())
        assertNotEquals(tap.renderToken, published().renderToken)
    }

    @Test
    fun theSoftDeadlineLeavesLoggingButTheJobWaitsForTheOutcome() {
        launch()
        coordinator.water.startLogging(41)
        dart.softDeadline = true
        dart.duringCommand = { assertTrue(coordinator.water.isLogging(41)) }
        val report = run(tapOfCurrentRender())
        assertEquals(CommandOutcome.COMMITTED, report.outcome)
        assertFalse(coordinator.water.isLogging(41))
        assertTrue(trace.indexOf("C soft deadline passed") < trace.indexOfFirst { it.startsWith("C transaction") })
    }

    @Test
    fun x1APublishRequestedDuringACommandRunsAfterItAndKeepsItsMarkerIntact() {
        launch()
        dart.duringCommand = {
            coordinator.requestPublish("arcRefresh")
            assertTrue(files.marker.exists())
        }
        run(tapOfCurrentRender())
        val lastP = trace.indexOfLast { it.startsWith("P start") }
        assertTrue(lastP > trace.indexOfFirst { it.startsWith("C end") })
        assertFalse(files.marker.exists())
        assertEquals(4, published().days.first().water!!.value)
    }

    @Test
    fun x2AnInvalidationRequestedDuringACommandRunsAfterIt() {
        launch()
        var answered: Boolean? = null
        dart.duringCommand = { coordinator.invalidate(1, "restore") { answered = it } }
        val tap = tapOfCurrentRender()
        run(tap)
        assertEquals(true, answered)
        assertFalse(files.snapshot.exists())
        assertTrue(trace.indexOf("X start (restore)") > trace.indexOfFirst { it.startsWith("C end") })
        // No old token writes afterwards.
        assertEquals(CommandReport.refused("noSnapshot"), run(tap))
    }

    @Test
    fun theTokenIsKeptAcrossUnchangedPublishesAndRotatedByAnyCommand() {
        launch()
        val first = published().renderToken
        coordinator.requestPublish("resume")
        executor.runAll()
        assertEquals(first, published().renderToken)
        dart.replies += CommandReply.Done(CommandOutcome.REFUSED, "goalReached")
        run(tapOfCurrentRender())
        assertNotEquals("a consumed token never comes back", first, published().renderToken)
    }

    @Test
    fun aBuilderThatSetsATokenOrBlockedIsRefused() {
        coordinator.attach(dart)
        dart.builds += BuildResult.Built(SnapshotFixture.json(renderToken = "AAAAAAAAAAAAAAAAAAAAAA"))
        coordinator.requestPublish("launch")
        executor.runAll()
        assertFalse(files.snapshot.exists())
    }

    @Test
    fun theMarkersStartIsInUnixSecondsExactly() {
        // F5E: never milliseconds. Diagnostic only: nothing expires a marker by it.
        val clocked = object : CommandEnvironment by env {
            override fun nowMillis() = 1_765_180_812_999L
        }
        val c = WidgetCommandCoordinator(AtomicSnapshotStore(files, ops), { RenderOutcome(1, 1, 0) }, executor, env = clocked)
        c.attach(dart)
        c.requestPublish("launch")
        executor.runAll()
        var marker: String? = null
        dart.duringCommand = { marker = files.marker.readText() }
        val reports = mutableListOf<CommandReport>()
        assertTrue(c.enqueueCommand(tapOfCurrentRender()) { reports += it })
        executor.runAll()
        assertEquals(CommandOutcome.COMMITTED, reports.single().outcome)
        val startedAt = (StrictJson.parse(marker!!) as Map<*, *>)["startedAt"]
        assertEquals(1_765_180_812L, (startedAt as Number).toLong())
    }

    @Test
    fun aMarkersStartIsNeverUsedForExpiry() {
        // A marker from long ago (or the far future) still blocks and is recovered the same way.
        launch()
        for (start in listOf(0L, 1L, 4_102_444_800_000L)) {
            files.marker.writeText("{\"date\":\"2026-11-30\",\"jobId\":\"0\",\"startedAt\":$start}")
            assertEquals("markerPresent", run(tapOfCurrentRender()).reason)
            assertFalse(files.marker.exists())
        }
        assertEquals(0, dart.transactions.size)
    }

    @Test
    fun theMarkerHoldsTheDateAJobIdAndTheStartAndNothingElse() {
        launch()
        var marker: String? = null
        dart.duringCommand = { marker = files.marker.readText() }
        run(tapOfCurrentRender())
        val fields = StrictJson.parse(marker!!) as Map<*, *>
        assertEquals(setOf("date", "jobId", "startedAt"), fields.keys)
        assertEquals("2026-12-08", fields["date"])
    }
}

/** H2 and the token format. */
class WidgetCommandParsingTest {
    private val good = mapOf<String, Any?>(
        "widgetId" to 41,
        "sessionId" to 7L,
        "date" to "2026-12-08",
        "value" to 3,
        "stamp" to 1_765_180_800L,
        "renderToken" to "AbCdEfGhIjKlMnOpQrSt-_",
    )

    private fun parse(map: Map<String, Any?>) = WidgetCommand.parse(map.keys) { map[it] }

    @Test
    fun aWellFormedCommandParses() {
        assertEquals(
            WidgetCommand(41, 7, LocalDate.of(2026, 12, 8), 3, 1_765_180_800, "AbCdEfGhIjKlMnOpQrSt-_"),
            parse(good),
        )
    }

    @Test
    fun anythingElseIsDropped() {
        val bad = listOf(
            good - "renderToken",
            good + ("extra" to 1),
            good + ("widgetId" to 41L),
            good + ("sessionId" to 7),
            good + ("value" to 3L),
            good + ("stamp" to 3),
            good + ("widgetId" to 0),
            good + ("sessionId" to 0L),
            good + ("value" to -1),
            good + ("value" to 100_001),
            good + ("stamp" to -1L),
            good + ("date" to "2026-12-8"),
            good + ("date" to "2026-13-01"),
            good + ("date" to "2026-02-30"),
            good + ("date" to 20261208),
            good + ("renderToken" to "short"),
            good + ("renderToken" to "AbCdEfGhIjKlMnOpQrSt+/"),
            good + ("renderToken" to "AbCdEfGhIjKlMnOpQrSt-_="),
            good + ("renderToken" to null),
        )
        for (map in bad) assertNull("$map", parse(map))
    }

    @Test
    fun tokensAre22Base64urlCharactersFrom128RandomBits() {
        val seen = (1..1000).map { RenderTokens.next() }.toSet()
        assertEquals(1000, seen.size)
        assertTrue(seen.all { RenderTokens.PATTERN.matches(it) })
        // RFC 4648 § 10 vectors, base64url without padding.
        assertEquals("", RenderTokens.encode(byteArrayOf()))
        assertEquals("Zg", RenderTokens.encode("f".toByteArray()))
        assertEquals("Zm8", RenderTokens.encode("fo".toByteArray()))
        assertEquals("Zm9v", RenderTokens.encode("foo".toByteArray()))
        assertEquals("Zm9vYmFy", RenderTokens.encode("foobar".toByteArray()))
        assertEquals("-_8", RenderTokens.encode(byteArrayOf(0xfb.toByte(), 0xff.toByte())))
    }

    @Test
    fun theWriterRoundTripsWhatTheParserReads() {
        val text = SnapshotFixture.json()
        assertEquals(text, StrictJson.write(StrictJson.parse(text)))
        val tricky = mapOf("a" to "quote \" back \\ line \n tab \t ctl \u0001 é")
        assertEquals(tricky, StrictJson.parse(StrictJson.write(tricky)))
    }
}
