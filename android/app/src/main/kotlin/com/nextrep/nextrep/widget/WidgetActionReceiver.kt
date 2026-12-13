package com.nextrep.nextrep.widget

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.util.Log
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Receives "+1 glass" (ANDROID_WIDGET_SPEC § 6.5, H1–H3, § 6.9).
 *
 * Not exported and without an intent filter: only NextRep's own explicit,
 * immutable PendingIntents reach it. It still trusts nothing it receives:
 *
 * 1. The action must be [QuickHydrationViews.ACTION_LOG_GLASS], and the
 *    extras exactly the six approved keys in their exact types and ranges
 *    (H2, [WidgetCommand.parse]); a Bundle that can't be read is dropped.
 * 2. The instance must be a bound Quick Hydration instance now (H2).
 * 3. It takes the broadcast asynchronously (`goAsync`), shows "Logging…"
 *    on the tapped instance (through the serial render path; no count),
 *    and hands the command to the coordinator's bounded queue. A full
 *    queue drops it.
 *
 * Every other check (marker, token, generation date, render version,
 * binding again, H7, H8) is the coordinator's and the transaction's.
 *
 * A guard on its own thread (never the main looper, which engine creation
 * can block) finishes the broadcast once at [GUARD_MS], before Android's
 * 10 s limit for a foreground broadcast. Finishing the broadcast isn't
 * finishing the command: the job keeps its marker until the outcome is
 * established, and nothing is retried.
 */
class WidgetActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val app = context.applicationContext
        val trace = tracer(app)
        if (intent.action != QuickHydrationViews.ACTION_LOG_GLASS) {
            trace("DROPPED (H2) action")
            return
        }
        val command = parse(intent)
        if (command == null) {
            trace("DROPPED (H2) extras")
            return
        }
        if (command.widgetId !in QuickHydrationViews.boundIds(app)) {
            trace("DROPPED (H2) not bound")
            return
        }
        val pending = goAsync()
        val finished = AtomicBoolean(false)
        var guard: ScheduledFuture<*>? = null
        val finish = { why: String ->
            if (finished.compareAndSet(false, true)) {
                guard?.cancel(false)
                pending.finish()
                trace("broadcast finished ($why)")
            }
        }
        guard = GUARD.schedule({ finish("guard") }, GUARD_MS, TimeUnit.MILLISECONDS)
        val coordinator = WidgetJobs.coordinator(app)
        coordinator.water.startLogging(command.widgetId)
        ArcProgressRenderer.renderOne(app, command.widgetId, "logging")
        val queued = coordinator.enqueueCommand(command) { report ->
            trace("command ${report.reason}")
            finish("job")
        }
        if (!queued) {
            trace("DROPPED queue full")
            coordinator.water.stopLogging(command.widgetId)
            ArcProgressRenderer.renderOne(app, command.widgetId, "queue full")
            finish("queue full")
        }
    }

    private fun parse(intent: Intent): WidgetCommand? = try {
        val extras = intent.extras ?: return null
        @Suppress("DEPRECATION")
        WidgetCommand.parse(extras.keySet()) { extras.get(it) }
    } catch (e: RuntimeException) {
        // A Bundle that can't be unparcelled (BadParcelableException and
        // the like): dropped, never partly read.
        null
    }

    private fun tracer(app: Context): (String) -> Unit {
        val debuggable = (app.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        // Decisions only: never extras, tokens or counts. Silent in release builds.
        return { if (debuggable) Log.d(TAG, "receiver: $it") }
    }

    companion object {
        private const val TAG = "NextRepWidget"

        /** Before the 10 s limit of a foreground broadcast under `goAsync` (13E1, P3). */
        const val GUARD_MS = 8_000L

        /** The guard's own thread: never the main looper (13E1, P6). */
        private val GUARD = Executors.newSingleThreadScheduledExecutor { runnable ->
            Thread(runnable, "nextrep-widget-guard").apply { isDaemon = true }
        }
    }
}
