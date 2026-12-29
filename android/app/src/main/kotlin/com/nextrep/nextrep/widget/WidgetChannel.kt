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
 * (ANDROID_WIDGET_SPEC § 5.3; engine-scoped, A2, so a publication
 * outlives an activity). Dart requests jobs (`requestPublish`,
 * `invalidate`, `release`); a publish job asks Dart to `buildSnapshot`.
 * Nothing else crosses it: no widget action reaches Dart here.
 *
 * Requests from Dart only enqueue a job and return. A build is asked for
 * on the main thread and awaited on the coordinator's thread, so neither
 * side waits for the other while holding anything the other needs.
 */
internal class WidgetChannel(context: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler, SnapshotSource {
    private val channel = MethodChannel(messenger, NAME)
    private val main = Handler(Looper.getMainLooper())
    private val coordinator = WidgetJobs.coordinator(context)
    private val waits = BuildWaits()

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

    /** The engine is going away: no more builds; a waiting one ends now (a late reply is ignored). */
    fun dispose() {
        channel.setMethodCallHandler(null)
        coordinator.detach(this)
        waits.dispose()
    }

    companion object {
        const val NAME = "com.nextrep.nextrep/widgets"
        private val REASON = Regex("^[A-Za-z:]{1,40}$")

        /** A trigger name for the trace; anything else is "unknown". */
        fun reasonOf(call: MethodCall): String =
            (call.argument<Any?>("reason") as? String)?.takeIf { REASON.matches(it) } ?: "unknown"

        /** The hold's number from Dart (an int or a long on the channel); 0 if absent. */
        fun holdOf(call: MethodCall): Long = (call.argument<Any?>("hold") as? Number)?.toLong() ?: 0L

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

    fun dispose() {
        synchronized(pending) {
            disposed = true
            pending.forEach { it.countDown() }
        }
    }
}
