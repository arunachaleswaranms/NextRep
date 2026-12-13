package com.nextrep.nextrep.widget

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference

/**
 * `com.nextrep.nextrep/widgets`, created with the process's one engine
 * (ANDROID_WIDGET_SPEC § 5.3; 13E3: engine-scoped, A2, so a command
 * outlives an activity). Dart requests jobs (`requestPublish`,
 * `invalidate`, `release`) and says whether commands can run
 * (`hostReady`); a publish job asks Dart to `buildSnapshot`, a command job
 * to `runCommand` and then `afterCommand`. Nothing else crosses it.
 *
 * Requests from Dart only enqueue a job and return. A build is asked for
 * on the main thread and awaited on the coordinator's thread, so neither
 * side waits for the other while holding anything the other needs.
 */
internal class WidgetChannel(context: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler, SnapshotSource, CommandHost {
    private val channel = MethodChannel(messenger, NAME)
    private val main = Handler(Looper.getMainLooper())
    private val coordinator = WidgetJobs.coordinator(context)
    private val waits = BuildWaits()
    private val host = HostState()

    init {
        channel.setMethodCallHandler(this)
        coordinator.attach(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val reason = reasonOf(call)
        when (call.method) {
            "requestPublish" -> {
                coordinator.requestPublish(reason)
                result.success(null)
            }
            "invalidate" -> coordinator.invalidate(holdOf(call), reason) { done ->
                main.post {
                    if (done) result.success(true) else result.error("invalidate_failed", "snapshot not deleted", null)
                }
            }
            "release" -> {
                coordinator.release(holdOf(call), reason)
                result.success(null)
            }
            "hostReady" -> {
                host.set(hostStatusOf(call))
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    override fun build(timeoutMs: Long): BuildResult {
        check(Looper.myLooper() != Looper.getMainLooper()) { "a build is never awaited on the main thread" }
        return waits.await(timeoutMs) { reply ->
            main.post {
                if (waits.disposed) {
                    reply(BuildResult.NotReady)
                    return@post
                }
                channel.invokeMethod(
                    "buildSnapshot",
                    null,
                    object : MethodChannel.Result {
                        override fun success(value: Any?) = reply(parse(value))

                        override fun error(code: String, message: String?, details: Any?) =
                            reply(BuildResult.Failed("dart error"))

                        override fun notImplemented() = reply(BuildResult.NotReady)
                    },
                )
            }
        }
    }

    override fun awaitHost(timeoutMs: Long): HostStatus = host.await(timeoutMs)

    override fun runCommand(args: Map<String, Any>, softTimeoutMs: Long, onSoftTimeout: () -> Unit): CommandReply {
        check(Looper.myLooper() != Looper.getMainLooper()) { "a command is never awaited on the main thread" }
        return waits.command(softTimeoutMs, onSoftTimeout) { reply ->
            main.post {
                if (waits.disposed) {
                    // Never sent: Dart didn't run it.
                    reply(CommandReply.NotReady)
                    return@post
                }
                channel.invokeMethod(
                    "runCommand",
                    args,
                    object : MethodChannel.Result {
                        override fun success(value: Any?) = reply(parseCommand(value))

                        // Dart's handler never throws: an error reply is unexplained, so unknown.
                        override fun error(code: String, message: String?, details: Any?) =
                            reply(CommandReply.Lost("dart error"))

                        // No handler at all: Dart never ran the command.
                        override fun notImplemented() = reply(CommandReply.NotReady)
                    },
                )
            }
        }
    }

    override fun afterCommand(outcome: String) {
        main.post {
            if (!waits.disposed) channel.invokeMethod("afterCommand", mapOf("outcome" to outcome))
        }
    }

    /**
     * The engine is going away: no more builds or commands; a waiting one
     * ends now (a late reply is ignored). The coordinator stops recovering
     * markers in this process **before** that waiting command is released
     * (F3): its transaction may still be running in a Dart isolate that
     * this process can't see end.
     */
    fun dispose() {
        channel.setMethodCallHandler(null)
        coordinator.engineDestroyed(this)
        waits.dispose()
        host.set(HostStatus.UNAVAILABLE)
    }

    companion object {
        const val NAME = "com.nextrep.nextrep/widgets"
        private val REASON = Regex("^[A-Za-z:]{1,40}$")

        /** A trigger name for the trace; anything else is "unknown". */
        fun reasonOf(call: MethodCall): String =
            (call.argument<Any?>("reason") as? String)?.takeIf { REASON.matches(it) } ?: "unknown"

        /** The hold's number from Dart (an int or a long on the channel); 0 if absent. */
        fun holdOf(call: MethodCall): Long = (call.argument<Any?>("hold") as? Number)?.toLong() ?: 0L

        /** Dart's `hostReady` status; anything else is unavailable (commands refused). */
        fun hostStatusOf(call: MethodCall): HostStatus = when (call.argument<Any?>("status")) {
            "ready" -> HostStatus.READY
            "needsUpdate" -> HostStatus.NEEDS_UPDATE
            else -> HostStatus.UNAVAILABLE
        }

        fun parseCommand(value: Any?): CommandReply {
            val map = value as? Map<*, *> ?: return CommandReply.Lost("unexpected reply")
            val reason = (map["reason"] as? String)?.takeIf { REASON.matches(it) } ?: "unknown"
            return when (map["outcome"]) {
                "committed" -> CommandReply.Done(CommandOutcome.COMMITTED, reason)
                "refused" -> CommandReply.Done(CommandOutcome.REFUSED, reason)
                "failedBeforeWrite" -> CommandReply.Done(CommandOutcome.FAILED_BEFORE_WRITE, reason)
                "unknown" -> CommandReply.Done(CommandOutcome.UNKNOWN, reason)
                "notReady" -> CommandReply.NotReady
                else -> CommandReply.Lost("unexpected outcome")
            }
        }

        fun parse(value: Any?): BuildResult {
            val map = value as? Map<*, *> ?: return BuildResult.Failed("unexpected reply")
            return when (map["outcome"]) {
                "ok" -> (map["json"] as? String)?.let { BuildResult.Built(it) } ?: BuildResult.Failed("no json")
                "notReady" -> BuildResult.NotReady
                else -> BuildResult.Failed("dart failed")
            }
        }
    }
}

/**
 * The builds a [WidgetChannel] is waiting for (F2, F3). A build waits on
 * the coordinator's thread for the engine's one reply, at most its
 * timeout. A reply after the timeout, or after [dispose], reaches nobody:
 * it can't complete a later build, and the job that asked has already
 * written nothing. [dispose] ends every waiting build now, as not ready.
 */
internal class BuildWaits {
    private val pending = mutableSetOf<CountDownLatch>()

    @Volatile
    var disposed = false
        private set

    /** Calls [ask] with a one-shot reply function and waits for its first reply, or [timeoutMs]. */
    fun await(timeoutMs: Long, ask: (reply: (BuildResult) -> Unit) -> Unit): BuildResult {
        val latch = CountDownLatch(1)
        val outcome = AtomicReference<BuildResult?>(null)
        synchronized(pending) {
            if (disposed) return BuildResult.NotReady
            pending += latch
        }
        return try {
            ask { result ->
                if (outcome.compareAndSet(null, result)) latch.countDown()
            }
            when {
                !latch.await(timeoutMs, TimeUnit.MILLISECONDS) -> BuildResult.Failed("timeout")
                else -> outcome.get() ?: BuildResult.NotReady // released by dispose()
            }
        } finally {
            synchronized(pending) { pending -= latch }
        }
    }

    /**
     * A command's reply (13E3): waits [softMs], then calls [onSoftTimeout]
     * once and keeps waiting, without a limit, for the one reply or
     * [dispose]. A command is never abandoned while Dart may still be in
     * its transaction: the job holds the queue (and the marker stays)
     * until the outcome is known or the engine is gone
     * ([CommandReply.Lost]: unknown).
     */
    fun command(
        softMs: Long,
        onSoftTimeout: () -> Unit,
        ask: (reply: (CommandReply) -> Unit) -> Unit,
    ): CommandReply {
        val latch = CountDownLatch(1)
        val outcome = AtomicReference<CommandReply?>(null)
        synchronized(pending) {
            if (disposed) return CommandReply.NotReady
            pending += latch
        }
        return try {
            ask { result ->
                if (outcome.compareAndSet(null, result)) latch.countDown()
            }
            if (!awaitUninterruptibly(latch, softMs)) {
                // Only a render: whatever it throws, the wait goes on (M3).
                try {
                    onSoftTimeout()
                } catch (e: Exception) {
                    // Nothing to do: the job's own render reports its outcome.
                }
                awaitUninterruptibly(latch, null)
            }
            // Released by dispose(): the engine is gone, the outcome unknown.
            outcome.get() ?: CommandReply.Lost("engine gone", engineGone = true)
        } finally {
            synchronized(pending) { pending -= latch }
        }
    }

    fun dispose() {
        synchronized(pending) {
            disposed = true
            pending.forEach { it.countDown() }
        }
    }

    /**
     * Waits for [latch], [timeoutMs] at most (null: no limit). An
     * interrupt doesn't end a command's wait (it could while the
     * transaction runs); it is restored for the thread afterwards.
     */
    private fun awaitUninterruptibly(latch: CountDownLatch, timeoutMs: Long?): Boolean {
        var interrupted = false
        val deadline = timeoutMs?.let { System.nanoTime() + TimeUnit.MILLISECONDS.toNanos(it) }
        try {
            while (true) {
                try {
                    if (deadline == null) {
                        latch.await()
                        return true
                    }
                    return latch.await(deadline - System.nanoTime(), TimeUnit.NANOSECONDS)
                } catch (e: InterruptedException) {
                    interrupted = true
                }
            }
        } finally {
            if (interrupted) Thread.currentThread().interrupt()
        }
    }
}

/** Whether the engine can run commands (13E3), as Dart last said. */
internal enum class HostStatus { READY, NEEDS_UPDATE, UNAVAILABLE }

/** Dart's `hostReady`, awaited by a command job on the coordinator's thread. */
internal class HostState {
    private val lock = Object()
    private var status: HostStatus? = null

    fun set(value: HostStatus) = synchronized(lock) {
        status = value
        lock.notifyAll()
    }

    /** The status once Dart has said it, or [HostStatus.UNAVAILABLE] after [timeoutMs]. */
    fun await(timeoutMs: Long): HostStatus = synchronized(lock) {
        val deadline = System.nanoTime() + TimeUnit.MILLISECONDS.toNanos(timeoutMs)
        while (status == null) {
            val left = TimeUnit.NANOSECONDS.toMillis(deadline - System.nanoTime())
            if (left <= 0) return HostStatus.UNAVAILABLE
            lock.wait(left)
        }
        status!!
    }
}
