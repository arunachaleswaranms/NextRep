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
 * `com.nextrep.nextrep/widgets`, created with MainActivity's engine
 * (ANDROID_WIDGET_SPEC § 5.3). Dart requests jobs (`requestPublish`,
 * `invalidate`, `release`); a publish job asks Dart to `buildSnapshot`.
 * Nothing else crosses it.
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
    private val pending = mutableSetOf<CountDownLatch>()

    @Volatile
    private var disposed = false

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
        if (disposed) return BuildResult.NotReady
        val latch = CountDownLatch(1)
        val outcome = AtomicReference<BuildResult>(BuildResult.NotReady)
        synchronized(pending) { pending += latch }
        main.post {
            if (disposed) {
                latch.countDown()
                return@post
            }
            channel.invokeMethod(
                "buildSnapshot",
                null,
                object : MethodChannel.Result {
                    override fun success(value: Any?) {
                        outcome.set(parse(value))
                        latch.countDown()
                    }

                    override fun error(code: String, message: String?, details: Any?) {
                        outcome.set(BuildResult.Failed("dart error"))
                        latch.countDown()
                    }

                    override fun notImplemented() {
                        outcome.set(BuildResult.NotReady)
                        latch.countDown()
                    }
                },
            )
        }
        return try {
            if (latch.await(timeoutMs, TimeUnit.MILLISECONDS)) outcome.get() else BuildResult.Failed("timeout")
        } finally {
            synchronized(pending) { pending -= latch }
        }
    }

    /** The engine is going away: no more builds; a waiting one ends now (a late reply is ignored). */
    fun dispose() {
        disposed = true
        channel.setMethodCallHandler(null)
        coordinator.detach(this)
        synchronized(pending) { pending.forEach { it.countDown() } }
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
