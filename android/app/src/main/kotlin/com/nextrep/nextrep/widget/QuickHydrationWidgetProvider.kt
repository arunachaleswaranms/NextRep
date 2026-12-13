package com.nextrep.nextrep.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.os.Bundle

/**
 * The Quick Hydration widget (ANDROID_WIDGET_SPEC § 6, Phase 13E3).
 *
 * Not exported, main process; its only intent filter is the AppWidget
 * service's `APPWIDGET_UPDATE`. Like Arc Progress, every callback only
 * renders from the existing snapshot through the process's one serial
 * render path: no database, no Flutter engine, no write or deletion of
 * the snapshot or the marker, no token rotation. Time and time-zone
 * changes and the midnight alarm reach it through Arc Progress's
 * provider, which renders both widgets (one alarm, no second time-change
 * receiver).
 *
 * The "+1 glass" button sends a broadcast to [WidgetActionReceiver], not
 * to this provider.
 */
class QuickHydrationWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        ArcProgressRenderer.renderAll(context, "update")
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle?,
    ) {
        ArcProgressRenderer.renderOne(context, appWidgetId, "resize")
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        // Each removed instance's "+1" is cancelled (M8), and only its own.
        // A command it already sent is still checked for binding by its
        // job before any marker (H10); one already accepted completes or
        // is recovered.
        for (id in appWidgetIds) QuickHydrationViews.cancel(context, id)
        ArcProgressRenderer.instancesRemoved(context, "water deleted")
    }

    override fun onDisabled(context: Context) {
        ArcProgressRenderer.instancesRemoved(context, "water disabled")
    }
}
