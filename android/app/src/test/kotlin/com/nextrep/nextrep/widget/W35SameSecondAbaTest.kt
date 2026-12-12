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

/**
 * Phase 13E3 review, F5A: W35 V1 on the coordinator with a fixed clock.
 * Today sets Water to v at second s, the published render carries (v, s)
 * and token T; the widget commits T at s; Today decrements at s. The
 * stored pair is exactly (v, s) again, so a guard of the version alone
 * (this fake's, and the Dart command's: `w35_v1_same_second_aba_test`)
 * would accept T's extras. S3 refuses T before any marker: no transaction,
 * so no progress or XP write. The fresh token commits once.
 */
class W35SameSecondAbaTest {
    private val root: File = Files.createTempDirectory("widget-w35").toFile()
    private val files = WidgetFiles(root)
    private val steps = Steps()
    private val dart = FakeDart().apply { stampStep = 0 } // every write in second s
    private var tokens = 0
    private lateinit var coordinator: WidgetCommandCoordinator
    private val env = object : CommandEnvironment {
        override fun ensureEngine(timeoutMs: Long): Boolean {
            coordinator.attach(dart)
            return true
        }

        override fun isBound(widgetId: Int) = widgetId == 41

        override fun newToken(): String = RenderTokens.encode(ByteArray(16) { (++tokens + it).toByte() })

        override fun nowMillis() = S * 1000 + 250
    }

    init {
        coordinator = WidgetCommandCoordinator(AtomicSnapshotStore(files, FaultyOps()), { RenderOutcome(1, 1, 0) }, steps, env = env)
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

    private fun pair() = published().days.first().water!!.let { it.value to it.stamp }

    private fun publish(reason: String) {
        coordinator.requestPublish(reason)
        steps.runAll()
    }

    private fun tap(): WidgetCommand {
        val s = published()
        val water = s.days.first().water!!
        return WidgetCommand(41, s.sessionId!!, s.generatedOn, water.value, water.stamp!!, s.renderToken!!)
    }

    private fun run(command: WidgetCommand): CommandReport {
        val reports = mutableListOf<CommandReport>()
        assertTrue(coordinator.enqueueCommand(command) { reports += it })
        steps.runAll()
        return reports.single()
    }

    @Test
    fun theSameSecondAbaIsRefusedByTheTokenWhereTheVersionAloneWouldAcceptIt() {
        // Today: v = 3 at s; the app publishes.
        dart.value = 3
        dart.stamp = S
        coordinator.attach(dart)
        publish("launch")
        val t = tap()
        assertEquals(3 to S, pair())

        // The widget commits T at s: (4, s), published with a new token.
        assertEquals(CommandOutcome.COMMITTED, run(t).outcome)
        assertEquals(4 to S, pair())
        val afterCommit = published().renderToken

        // Today's "−" at s: (3, s) again; Today's change publishes.
        dart.value = 3
        publish("arcRefresh")
        assertEquals("A → B → A in one second", t.value to t.stamp, pair())
        val fresh = published().renderToken!!
        assertNotEquals(t.renderToken, fresh)
        assertNotEquals(afterCommit, fresh)

        // The version alone would accept T's extras.
        assertTrue(t.value == dart.value && t.stamp == dart.stamp && t.sessionId == dart.sessionId)

        // S3: T is refused before any marker; nothing reaches Dart.
        val transactions = dart.transactions.size
        assertEquals(CommandReport.refused("tokenNotCurrent"), run(t))
        assertEquals(transactions, dart.transactions.size)
        assertEquals(1, dart.commits)
        assertFalse(files.marker.exists())
        assertEquals(3 to S, pair())

        // The fresh token (same pair, new token) commits once; then it is consumed.
        val next = tap()
        assertEquals(fresh, next.renderToken)
        assertEquals(t.value to t.stamp, next.value to next.stamp)
        assertEquals(CommandOutcome.COMMITTED, run(next).outcome)
        assertEquals(2, dart.commits)
        assertEquals(CommandReport.refused("tokenNotCurrent"), run(next))
        assertEquals(CommandReport.refused("tokenNotCurrent"), run(t))
        assertEquals(2, dart.commits)
    }

    private companion object {
        const val S = 1_765_186_215L // 2026-12-08 09:30:15 UTC
    }
}
