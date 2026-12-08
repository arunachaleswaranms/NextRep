package com.nextrep.nextrep.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.view.View
import android.widget.RemoteViews
import com.nextrep.nextrep.MainActivity
import com.nextrep.nextrep.R
import java.time.LocalDate

/**
 * Builds the Arc Progress `RemoteViews` from the snapshot alone and updates
 * the bound instances. Read only (M6): it reads `snapshot.json` and checks
 * whether a marker exists, and never writes, renames or deletes either.
 */
internal object ArcProgressRenderer {
    fun boundIds(context: Context): IntArray =
        AppWidgetManager.getInstance(context)
            .getAppWidgetIds(ComponentName(context, ArcProgressWidgetProvider::class.java))

    /** Every bound instance, from one read of the files; keeps the midnight alarm in step. */
    fun renderAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        val ids = boundIds(context)
        if (ids.isEmpty()) {
            MidnightAlarm.cancel(context)
            return
        }
        val content = currentContent(context)
        for (id in ids) manager.updateAppWidget(id, views(context, content, manager.getAppWidgetOptions(id)))
        MidnightAlarm.schedule(context)
    }

    /** One instance whose size changed; ignored unless it is bound to this provider. */
    fun renderOne(context: Context, appWidgetId: Int) {
        if (appWidgetId !in boundIds(context)) return
        val manager = AppWidgetManager.getInstance(context)
        manager.updateAppWidget(appWidgetId, views(context, currentContent(context), manager.getAppWidgetOptions(appWidgetId)))
        MidnightAlarm.schedule(context)
    }

    private fun currentContent(context: Context): ArcWidgetContent {
        val reader = WidgetFileReader(WidgetFiles(context.noBackupFilesDir))
        // The device's local date now, with the default time zone as it is
        // now (a time-zone broadcast updates it before we run).
        return ArcWidgetPresenter.present(reader.read(), reader.marker(), LocalDate.now())
    }

    private fun views(context: Context, content: ArcWidgetContent, options: Bundle?): RemoteViews {
        val fontScale = context.resources.configuration.fontScale
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // Responsive layouts (API 31+): one view per size the launcher
            // may use, each fitted to that size and the current text scale.
            @Suppress("DEPRECATION")
            val reported = options?.getParcelableArrayList<SizeF>(AppWidgetManager.OPTION_APPWIDGET_SIZES)
            val sizes = (reported?.takeIf { it.isNotEmpty() } ?: FALLBACK_SIZES).distinct().take(MAX_SIZES)
            return RemoteViews(
                sizes.associateWith { size ->
                    build(context, content, ArcWidgetSizing.fit(content, size.width.toInt(), size.height.toInt(), fontScale))
                },
            )
        }
        // API 24–30: no size maps. The size from the actual options: the
        // width is OPTION_APPWIDGET_MIN_WIDTH in portrait, and the height the
        // smaller one the launcher may give (13E1: narrow pre-31 placements).
        val portrait = context.resources.configuration.orientation != Configuration.ORIENTATION_LANDSCAPE
        val minW = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH) ?: 0
        val maxW = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH) ?: 0
        val minH = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT) ?: 0
        val maxH = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT) ?: 0
        val width = (if (portrait) minW else maxW).takeIf { it > 0 } ?: DEFAULT_WIDTH_DP
        val height = (if (portrait) maxH else minH).takeIf { it > 0 } ?: DEFAULT_HEIGHT_DP
        return build(context, content, ArcWidgetSizing.fit(content, width, height, fontScale))
    }

    private fun build(context: Context, content: ArcWidgetContent, fit: ArcFit): RemoteViews {
        val layout = when (fit.layout) {
            ArcLayout.NARROW -> R.layout.arc_widget_narrow
            ArcLayout.WIDE -> R.layout.arc_widget_wide
            ArcLayout.LARGE -> R.layout.arc_widget_large
        }
        val views = RemoteViews(context.packageName, layout)
        views.setTextViewText(R.id.arc_title, content.title)
        views.setInt(R.id.arc_title, "setMaxLines", fit.titleLines)
        views.setViewVisibility(R.id.arc_title, if (fit.showTitle) View.VISIBLE else View.GONE)
        if (fit.layout == ArcLayout.NARROW) {
            // Its mark too, so a date-only render isn't pushed down by an empty row.
            views.setViewVisibility(R.id.arc_title_row, if (fit.showTitle) View.VISIBLE else View.GONE)
        }
        val detail = if (fit.shortDetail) content.detailShort else content.detail
        views.setTextViewText(R.id.arc_detail, detail ?: "")
        views.setViewVisibility(R.id.arc_detail, if (fit.showDetail) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.arc_date, (if (fit.shortDate) content.dateShort else content.dateLabel) ?: "")
        views.setViewVisibility(R.id.arc_date, if (fit.showDate) View.VISIBLE else View.GONE)
        views.setInt(R.id.arc_date, "setMaxLines", fit.dateLines)
        views.setTextViewText(R.id.arc_badge, content.badge ?: "")
        views.setViewVisibility(R.id.arc_badge, if (fit.showBadge) View.VISIBLE else View.GONE)
        views.setInt(R.id.arc_badge, "setMaxLines", fit.badgeLines)
        val percent = content.arcPercent ?: 0
        views.setProgressBar(R.id.arc_bar, 100, percent, false)
        views.setViewVisibility(R.id.arc_bar, if (fit.showArcBar) View.VISIBLE else View.GONE)
        if (fit.layout != ArcLayout.NARROW) {
            views.setTextViewText(R.id.arc_percent, content.arcPercentLabel ?: "")
            views.setViewVisibility(R.id.arc_arc_row, if (fit.showArcRow) View.VISIBLE else View.GONE)
        }
        if (fit.layout == ArcLayout.LARGE) {
            views.setViewVisibility(R.id.arc_wordmark, if (fit.showWordmark) View.VISIBLE else View.GONE)
            views.setProgressBar(R.id.arc_habits_bar, content.habitsTotal ?: 1, content.habitsDone ?: 0, false)
            views.setViewVisibility(R.id.arc_habits_bar, if (fit.showHabitsBar) View.VISIBLE else View.GONE)
        }
        // One spoken summary of exactly the rows this size shows.
        views.setContentDescription(R.id.arc_root, ArcWidgetPresenter.spoken(content, fit))
        views.setOnClickPendingIntent(R.id.arc_root, openApp(context))
        return views
    }

    /**
     * Opens NextRep the way its launcher icon does: an explicit
     * MainActivity intent, MAIN / LAUNCHER, no data URI and no extras, so
     * the router decides where to land (Today, the saved setup, onboarding
     * or a finished Arc) and the existing task is brought forward rather
     * than duplicated. Immutable; it performs no write.
     */
    fun openApp(context: Context): PendingIntent = PendingIntent.getActivity(
        context,
        OPEN_REQUEST_CODE,
        Intent(context, MainActivity::class.java)
            .setAction(Intent.ACTION_MAIN)
            .addCategory(Intent.CATEGORY_LAUNCHER)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    private const val OPEN_REQUEST_CODE = 0
    private const val DEFAULT_WIDTH_DP = 110
    private const val DEFAULT_HEIGHT_DP = 50
    private const val MAX_SIZES = 8

    /** Used on API 31+ when the launcher reports no sizes yet. */
    private val FALLBACK_SIZES = listOf(
        SizeF(110f, 50f),
        SizeF(180f, 50f),
        SizeF(110f, 110f),
        SizeF(180f, 110f),
        SizeF(250f, 160f),
    )
}
