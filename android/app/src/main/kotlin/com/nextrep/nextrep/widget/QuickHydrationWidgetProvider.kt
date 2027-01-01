package com.nextrep.nextrep.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.os.Bundle

/**
 * The NextRep Water widget (ANDROID_WIDGET_SPEC § 6): read-only since
 * Phase 13I-B. The class keeps the name it shipped with in development
 * builds (Quick Hydration), so a placed widget survives the update.
 *
 * Not exported, main process; its only intent filter is the AppWidget
 * service's `APPWIDGET_UPDATE`. Like Arc Progress, every callback only
 * renders from the existing snapshot through the process's one serial
 * render path: no database, no Flutter engine, no write or deletion of
 * the snapshot or the marker. Time and time-zone changes and the midnight
 * alarm reach it through Arc Progress's provider, which renders both
 * widgets (one alarm, no second time-change receiver).
 *
 * Its two taps only open NextRep ([QuickHydrationViews]); none logs.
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
        ArcProgressRenderer.instancesRemoved(context, "water deleted")
    }

    override fun onDisabled(context: Context) {
        ArcProgressRenderer.instancesRemoved(context, "water disabled")
    }
}
