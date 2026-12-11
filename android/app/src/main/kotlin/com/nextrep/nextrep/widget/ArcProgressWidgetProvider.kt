package com.nextrep.nextrep.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.os.Bundle

/**
 * The read-only Arc Progress widget (ANDROID_WIDGET_SPEC § 4, Phase 13E2).
 *
 * Not exported, main process. It receives only the AppWidget service's
 * broadcasts, the system's time and time-zone changes (protected
 * broadcasts) and NextRep's own explicit midnight alarm. Every callback
 * only renders from the existing snapshot, through the process's one
 * serial render path ([ArcProgressRenderer], [SerialRenderer]): no
 * database, no Flutter engine, no write or deletion of the snapshot or the
 * marker, no network, no tracking.
 *
 * Instance ids from an intent are never trusted: every render covers the
 * instances `AppWidgetManager` reports as bound, and an options change for
 * an id that isn't bound is ignored.
 */
class ArcProgressWidgetProvider : AppWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            // A clock or time-zone change (A16), or the next local midnight:
            // re-render every instance from the existing snapshot and
            // recompute the next midnight. Nothing is written or deleted.
            Intent.ACTION_TIME_CHANGED -> ArcProgressRenderer.renderAll(context, "time")
            Intent.ACTION_TIMEZONE_CHANGED -> ArcProgressRenderer.renderAll(context, "timezone")
            MidnightAlarm.ACTION -> ArcProgressRenderer.renderAll(context, "midnight")
            else -> super.onReceive(context, intent)
        }
    }

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        ArcProgressRenderer.renderAll(context, "update")
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle?,
    ) {
        // The size is re-read from AppWidgetManager on every render.
        ArcProgressRenderer.renderOne(context, appWidgetId, "resize")
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        // Nothing per instance is stored. The alarm goes with the last one,
        // decided under the render lock so that a render in progress can't
        // re-arm it afterwards (F2).
        ArcProgressRenderer.instancesRemoved(context, "deleted")
    }

    override fun onDisabled(context: Context) {
        ArcProgressRenderer.instancesRemoved(context, "disabled")
    }
}
