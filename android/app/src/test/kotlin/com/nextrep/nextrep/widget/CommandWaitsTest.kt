package com.nextrep.nextrep.widget

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger

/**
 * Phase 13E3: the engine waits a command job relies on. A command's reply
 * is awaited past its soft deadline for as long as Dart may still be in
 * the transaction (M3); only the engine going away ends the wait, as an
 * unknown outcome. Dart's `hostReady` decides whether a command may run.
 */
class CommandWaitsTest {
    private val pool = Executors.newCachedThreadPool()

    @Test
    fun `a prompt reply returns without the soft deadline`() {
        val waits = BuildWaits()
        val soft = AtomicInteger()
        val reply = waits.command(1_000, { soft.incrementAndGet() }) { answer ->
            answer(CommandReply.Done(CommandOutcome.COMMITTED, "committed"))
        }
        assertEquals(CommandReply.Done(CommandOutcome.COMMITTED, "committed"), reply)
        assertEquals(0, soft.get())
    }

    @Test
    fun `a late reply is still awaited after the soft deadline, never abandoned`() {
        val waits = BuildWaits()
        val soft = CountDownLatch(1)
        var answer: ((CommandReply) -> Unit)? = null
        val job = pool.submit<CommandReply> {
            waits.command(50, { soft.countDown() }) { answer = it }
        }
        assertTrue("soft deadline passed", soft.await(2, TimeUnit.SECONDS))
        Thread.sleep(200)
        assertTrue("still waiting for the transaction", !job.isDone)
        answer!!(CommandReply.Done(CommandOutcome.UNKNOWN, "persistence"))
        assertEquals(CommandReply.Done(CommandOutcome.UNKNOWN, "persistence"), job.get(2, TimeUnit.SECONDS))
    }

    @Test
    fun `the engine going away ends a waiting command as lost (unknown), and a late reply reaches nobody`() {
        val waits = BuildWaits()
        var answer: ((CommandReply) -> Unit)? = null
        val asked = CountDownLatch(1)
        val job = pool.submit<CommandReply> {
            waits.command(10, {}) {
                answer = it
                asked.countDown()
            }
        }
        assertTrue(asked.await(2, TimeUnit.SECONDS))
        Thread.sleep(50)
        waits.dispose()
        assertTrue(job.get(2, TimeUnit.SECONDS) is CommandReply.Lost)
        answer!!(CommandReply.Done(CommandOutcome.COMMITTED, "committed")) // ignored
    }

    @Test
    fun `after disposal a command never reaches Dart`() {
        val waits = BuildWaits()
        waits.dispose()
        var asked = false
        assertEquals(CommandReply.NotReady, waits.command(10, {}) { asked = true })
        assertTrue(!asked)
    }

    @Test
    fun `only the first reply counts`() {
        val waits = BuildWaits()
        val reply = waits.command(1_000, {}) { answer ->
            answer(CommandReply.Done(CommandOutcome.REFUSED, "staleRender"))
            answer(CommandReply.Done(CommandOutcome.COMMITTED, "committed"))
        }
        assertEquals(CommandReply.Done(CommandOutcome.REFUSED, "staleRender"), reply)
    }

    @Test
    fun `host status waits for Dart, then reports what it said`() {
        val host = HostState()
        pool.submit {
            Thread.sleep(100)
            host.set(HostStatus.NEEDS_UPDATE)
        }
        assertEquals(HostStatus.NEEDS_UPDATE, host.await(2_000))
        host.set(HostStatus.READY)
        assertEquals(HostStatus.READY, host.await(0))
    }

    @Test
    fun `host status never heard is unavailable after the timeout`() {
        val started = System.nanoTime()
        assertEquals(HostStatus.UNAVAILABLE, HostState().await(100))
        assertTrue(TimeUnit.NANOSECONDS.toMillis(System.nanoTime() - started) >= 90)
    }

    @Test
    fun `command replies parse strictly`() {
        assertEquals(
            CommandReply.Done(CommandOutcome.FAILED_BEFORE_WRITE, "persistence"),
            WidgetChannel.parseCommand(mapOf("outcome" to "failedBeforeWrite", "reason" to "persistence")),
        )
        assertEquals(CommandReply.NotReady, WidgetChannel.parseCommand(mapOf("outcome" to "notReady")))
        assertTrue(WidgetChannel.parseCommand(mapOf("outcome" to "committedTwice")) is CommandReply.Lost)
        assertTrue(WidgetChannel.parseCommand("committed") is CommandReply.Lost)
        // A reason that isn't a short code is never carried into the trace.
        assertEquals(
            CommandReply.Done(CommandOutcome.REFUSED, "unknown"),
            WidgetChannel.parseCommand(mapOf("outcome" to "refused", "reason" to "8 / 8 glasses")),
        )
    }
}
