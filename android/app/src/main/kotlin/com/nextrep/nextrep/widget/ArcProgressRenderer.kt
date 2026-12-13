package com.nextrep.nextrep.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.res.Configuration
import android.graphics.Paint
import android.graphics.Typeface
import android.os.Build
import android.os.Bundle
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.TextPaint
import android.text.style.ForegroundColorSpan
import android.util.Log
import android.util.SizeF
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import com.nextrep.nextrep.MainActivity
import com.nextrep.nextrep.R
import java.time.LocalDate
import kotlin.math.roundToInt

/**
 * Builds the Arc Progress `RemoteViews` from the snapshot alone and updates
 * the bound instances, through the process's one [SerialRenderer] (F2),
 * which renders Quick Hydration too ([QuickHydrationViews], 13E3).
 * Read only (M6): it reads `snapshot.json` and checks whether a marker
 * exists, and never writes, renames or deletes either.
 */
internal object ArcProgressRenderer {
    private const val TAG = "NextRepWidget"

    @Volatile
    private var serial: SerialRenderer? = null

    /** The process's one render path, created on first use. */
    fun serial(context: Context): SerialRenderer =
        serial ?: synchronized(this) {
            serial ?: create(context.applicationContext).also { serial = it }
        }

    private fun create(app: Context): SerialRenderer {
        ConfigurationRerender.install(app)
        val debuggable = (app.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        // States and instance counts only: never snapshot content. Silent in release builds.
        return SerialRenderer(AndroidRenderHost(app)) { if (debuggable) Log.d(TAG, it) }
    }

    fun renderAll(context: Context, reason: String): RenderOutcome = serial(context).renderAll(reason)

    fun renderOne(context: Context, appWidgetId: Int, reason: String): RenderOutcome =
        serial(context).renderOne(appWidgetId, reason)

    fun instancesRemoved(context: Context, reason: String) {
        serial(context).instancesRemoved(reason)
    }

    fun boundIds(context: Context): IntArray =
        AppWidgetManager.getInstance(context)
            .getAppWidgetIds(ComponentName(context, ArcProgressWidgetProvider::class.java))

    private class AndroidRenderHost(private val app: Context) : RenderHost {
        override fun boundIds(): IntArray = ArcProgressRenderer.boundIds(app)

        override fun content(): ArcWidgetContent {
            val reader = WidgetFileReader(WidgetFiles(app.noBackupFilesDir))
            // The device's local date now, with the default time zone as it
            // is now (a time-zone broadcast updates it before we run).
            return ArcWidgetPresenter.present(reader.read(), reader.marker(), LocalDate.now())
        }

        override fun deliver(id: Int, content: ArcWidgetContent) {
            val manager = AppWidgetManager.getInstance(app)
            manager.updateAppWidget(id, views(app, content, manager.getAppWidgetOptions(id)))
        }

        override fun scheduleMidnight() = MidnightAlarm.schedule(app)

        override fun cancelMidnight() = MidnightAlarm.cancel(app)

        override fun waterIds(): IntArray = QuickHydrationViews.boundIds(app)

        override fun waterInputs(): WaterInputs {
            val reader = WidgetFileReader(WidgetFiles(app.noBackupFilesDir))
            val water = WidgetJobs.water
            return WaterInputs(reader.read(), reader.marker(), LocalDate.now(), water.notice, water.loggingIds())
        }

        override fun deliverWater(id: Int, content: WaterWidgetContent) = QuickHydrationViews.deliver(app, id, content)
    }

    /** The views for one instance at the sizes its options report. */
    fun views(context: Context, content: ArcWidgetContent, options: Bundle?): RemoteViews {
        val metrics = AndroidTextMetrics(context)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // Responsive layouts (API 31+): one view per size the launcher
            // may use, each fitted to that size and the current text scale.
            @Suppress("DEPRECATION")
            val reported = options?.getParcelableArrayList<SizeF>(AppWidgetManager.OPTION_APPWIDGET_SIZES)
            val sizes = (reported?.takeIf { it.isNotEmpty() } ?: FALLBACK_SIZES).distinct().take(MAX_SIZES)
            return RemoteViews(
                sizes.associateWith { size ->
                    build(context, content, ArcWidgetSizing.fit(content, size.width, size.height, metrics))
                },
            )
        }
        // API 24–30: no size maps. The size from the actual options: the
        // width is OPTION_APPWIDGET_MIN_WIDTH in portrait, and the height
        // OPTION_APPWIDGET_MAX_HEIGHT (13E1: narrow pre-31 placements).
        val portrait = context.resources.configuration.orientation != Configuration.ORIENTATION_LANDSCAPE
        val minW = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH) ?: 0
        val maxW = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH) ?: 0
        val minH = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT) ?: 0
        val maxH = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT) ?: 0
        val width = (if (portrait) minW else maxW).takeIf { it > 0 } ?: DEFAULT_WIDTH_DP
        val height = (if (portrait) maxH else minH).takeIf { it > 0 } ?: DEFAULT_HEIGHT_DP
        return build(context, content, ArcWidgetSizing.fit(content, width.toFloat(), height.toFloat(), metrics))
    }

    private fun build(context: Context, content: ArcWidgetContent, fit: ArcFit): RemoteViews {
        // Only views the chosen layout has: an action on a missing view
        // would make the launcher show "Problem loading widget".
        val compact = fit.style.compact
        val layout = when {
            compact -> R.layout.arc_widget_compact
            fit.layout == ArcLayout.NARROW -> R.layout.arc_widget_narrow
            fit.layout == ArcLayout.WIDE -> R.layout.arc_widget_wide
            else -> R.layout.arc_widget_large
        }
        val large = !compact && fit.layout == ArcLayout.LARGE
        val views = RemoteViews(context.packageName, layout)
        // Padding and the mark: decoration, given up before any meaning.
        val density = context.resources.displayMetrics.density
        val padH = when {
            fit.style.tight -> ArcWidgetSizing.TIGHT_PADDING_H_DP
            compact -> ArcWidgetSizing.COMPACT_PADDING_H_DP
            else -> ArcWidgetSizing.PADDING_H_DP
        }
        val padV = if (compact) ArcWidgetSizing.COMPACT_PADDING_V_DP else ArcWidgetSizing.PADDING_V_DP
        val h = (padH * density).roundToInt()
        val v = (padV * density).roundToInt()
        views.setViewPadding(if (large) R.id.arc_content else R.id.arc_root, h, v, h, v)
        if (!compact) views.setViewVisibility(R.id.arc_mark, if (fit.showMark) View.VISIBLE else View.GONE)

        views.setTextViewText(R.id.arc_title, fit.title)
        views.setTextViewTextSize(R.id.arc_title, TypedValue.COMPLEX_UNIT_SP, fit.titleSp)
        views.setInt(R.id.arc_title, "setMaxLines", fit.titleLines)
        views.setViewVisibility(R.id.arc_title, if (fit.showTitle) View.VISIBLE else View.GONE)
        if (!compact && fit.layout == ArcLayout.NARROW) {
            // Its mark too, so a date-only render isn't pushed down by an empty row.
            views.setViewVisibility(R.id.arc_title_row, if (fit.showTitle) View.VISIBLE else View.GONE)
        }
        views.setTextViewText(R.id.arc_detail, detailText(context, fit))
        views.setTextViewTextSize(R.id.arc_detail, TypedValue.COMPLEX_UNIT_SP, fit.detailSp)
        views.setInt(R.id.arc_detail, "setMaxLines", fit.detailLines)
        views.setViewVisibility(R.id.arc_detail, if (fit.showDetail) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.arc_date, fit.date ?: "")
        views.setInt(R.id.arc_date, "setMaxLines", fit.dateLines)
        views.setViewVisibility(R.id.arc_date, if (fit.showDate && !fit.dateInline) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.arc_badge, content.badge ?: "")
        views.setInt(R.id.arc_badge, "setMaxLines", fit.badgeLines)
        views.setViewVisibility(R.id.arc_badge, if (fit.showBadge) View.VISIBLE else View.GONE)
        val percent = content.arcPercent ?: 0
        views.setProgressBar(R.id.arc_bar, 100, percent, false)
        views.setViewVisibility(R.id.arc_bar, if (fit.showArcBar) View.VISIBLE else View.GONE)
        if (!compact && fit.layout != ArcLayout.NARROW) {
            views.setTextViewText(R.id.arc_percent, content.arcPercentLabel ?: "")
            views.setViewVisibility(R.id.arc_arc_row, if (fit.showArcRow) View.VISIBLE else View.GONE)
        }
        if (large) {
            views.setViewVisibility(R.id.arc_wordmark, if (fit.showWordmark) View.VISIBLE else View.GONE)
            views.setProgressBar(R.id.arc_habits_bar, content.habitsTotal ?: 1, content.habitsDone ?: 0, false)
            views.setViewVisibility(R.id.arc_habits_bar, if (fit.showHabitsBar) View.VISIBLE else View.GONE)
        }
        // One spoken summary of the widget, in full wording at every size.
        views.setContentDescription(R.id.arc_root, ArcWidgetPresenter.spoken(content, fit))
        views.setOnClickPendingIntent(R.id.arc_root, openApp(context))
        return views
    }

    /**
     * The detail's line; in the final compact fallback, with the date after
     * it in the date's own colour ("4/6 habits · 8 Dec").
     */
    private fun detailText(context: Context, fit: ArcFit): CharSequence {
        val detail = fit.detail ?: return ""
        if (!fit.dateInline || fit.date == null) return detail
        return SpannableStringBuilder(detail).apply {
            val start = length
            append(ArcWidgetSizing.INLINE_SEPARATOR).append(fit.date)
            setSpan(
                ForegroundColorSpan(context.getColor(R.color.arc_widget_text_secondary)),
                start,
                length,
                Spanned.SPAN_EXCLUSIVE_EXCLUSIVE,
            )
        }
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

/**
 * Text measured with the device's own default font at the current text
 * scale, as the launcher draws the widget's TextViews (the layouts set no
 * font family). `TypedValue.applyDimension` applies the user's scale,
 * including Android 14's non-linear scaling of large text.
 */
internal class AndroidTextMetrics(context: Context) : TextMetrics {
    private val display = context.resources.displayMetrics
    private val paint = TextPaint(Paint.ANTI_ALIAS_FLAG)

    private fun size(sp: Float, bold: Boolean) {
        paint.textSize = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, sp, display)
        paint.typeface = if (bold) Typeface.DEFAULT_BOLD else Typeface.DEFAULT
    }

    override fun width(text: String, sp: Float, bold: Boolean): Float {
        size(sp, bold)
        return paint.measureText(text) / display.density
    }

    override fun lineHeight(sp: Float): Float {
        size(sp, false)
        val fm = paint.fontMetricsInt
        return (fm.bottom - fm.top) / display.density
    }

    override fun lineStep(sp: Float): Float {
        size(sp, false)
        val fm = paint.fontMetricsInt
        return (fm.descent - fm.ascent) / display.density
    }
}
