package com.nextrep.nextrep.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.res.Configuration
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.util.SizeF
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import com.nextrep.nextrep.R
import kotlin.math.roundToInt

/**
 * Builds the Quick Hydration `RemoteViews` and its "+1 glass"
 * PendingIntent (Phase 13E3, ANDROID_WIDGET_SPEC § 6.1, § 6.5, H1, H3).
 * Called only by the process's one [SerialRenderer], under its lock.
 *
 * Read only (M6): it never writes, renames or deletes the snapshot or the
 * marker. It manages one platform object per instance: the "+1"
 * PendingIntent, an explicit broadcast to [WidgetActionReceiver] with a
 * fixed action, request code = the instance id, `FLAG_IMMUTABLE |
 * FLAG_CANCEL_CURRENT`. Every render that draws "+1" replaces the
 * instance's previous PendingIntent (the old one is cancelled: a held
 * copy is CANCELED); every render that hides "+1" cancels it, and so does
 * the instance's removal. Another instance's PendingIntent is never
 * touched (its request code differs).
 */
internal object QuickHydrationViews {
    /** The one action "+1" sends. Fixed; never derived from input. */
    const val ACTION_LOG_GLASS = "com.nextrep.nextrep.widget.action.LOG_GLASS"

    private const val DEFAULT_WIDTH_DP = 110
    private const val DEFAULT_HEIGHT_DP = 50
    private const val MAX_SIZES = 8

    /** Used on API 31+ when the launcher reports no sizes yet. */
    private val FALLBACK_SIZES = listOf(
        SizeF(110f, 50f),
        SizeF(180f, 50f),
        SizeF(110f, 110f),
        SizeF(250f, 80f),
    )

    fun boundIds(context: Context): IntArray =
        AppWidgetManager.getInstance(context)
            .getAppWidgetIds(ComponentName(context, QuickHydrationWidgetProvider::class.java))

    /** Renders [content] on instance [id]. */
    fun deliver(context: Context, id: Int, content: WaterWidgetContent) {
        val manager = AppWidgetManager.getInstance(context)
        val metrics = AndroidTextMetrics(context)
        val sizes = sizes(context, manager.getAppWidgetOptions(id))
        val fits = sizes.associateWith { WaterWidgetSizing.fit(content, it.width, it.height, metrics) }
        if ((context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0) {
            // Sizes and choices only, never content. Silent in release builds.
            for ((size, fit) in fits) {
                Log.d(
                    "NextRepWidget",
                    "water fit $id ${size.width}x${size.height}: ${fit.layout} " +
                        "style ${WaterWidgetSizing.STYLES.indexOf(fit.style)} button=${fit.showButton} " +
                        "withheld=${fit.actionWithheld} complete=${fit.complete}",
                )
            }
        }
        val action = content.action?.takeIf { fits.values.any { it.showButton } }
        // The previous "+1" of this instance is cancelled either way: a
        // render that draws it replaces it, one that doesn't removes it.
        val press = if (action != null) pendingIntent(context, action.command(id)) else null
        if (press == null) cancel(context, id)
        val views = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            RemoteViews(fits.mapValues { (_, fit) -> build(context, content, fit, press) })
        } else {
            build(context, content, fits.values.single(), press)
        }
        manager.updateAppWidget(id, views)
    }

    /** Cancels instance [id]'s "+1", if there is one (H3, M8). */
    fun cancel(context: Context, id: Int) {
        PendingIntent.getBroadcast(
            context,
            id,
            baseIntent(context),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_NO_CREATE,
        )?.cancel()
    }

    /** The "+1" of one render on one instance: explicit, immutable, replacing the instance's previous one. */
    fun pendingIntent(context: Context, command: WidgetCommand): PendingIntent = PendingIntent.getBroadcast(
        context,
        command.widgetId,
        baseIntent(context).putExtras(extras(command)),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_CANCEL_CURRENT,
    )

    private fun baseIntent(context: Context): Intent =
        Intent(context, WidgetActionReceiver::class.java).setAction(ACTION_LOG_GLASS)

    /** Exactly the six approved extras, in their exact types (H1). */
    fun extras(command: WidgetCommand) = Bundle().apply {
        putInt(WidgetCommand.EXTRA_WIDGET_ID, command.widgetId)
        putLong(WidgetCommand.EXTRA_SESSION_ID, command.sessionId)
        putString(WidgetCommand.EXTRA_DATE, command.date.toString())
        putInt(WidgetCommand.EXTRA_VALUE, command.value)
        putLong(WidgetCommand.EXTRA_STAMP, command.stamp)
        putString(WidgetCommand.EXTRA_TOKEN, command.renderToken)
    }

    /**
     * The sizes to fit: on API 31+ every size the launcher may use; on
     * API 24–30 the one size from the actual options (the width is
     * OPTION_APPWIDGET_MIN_WIDTH in portrait and the height
     * OPTION_APPWIDGET_MAX_HEIGHT, as for Arc Progress).
     */
    private fun sizes(context: Context, options: Bundle?): List<SizeF> {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            @Suppress("DEPRECATION")
            val reported = options?.getParcelableArrayList<SizeF>(AppWidgetManager.OPTION_APPWIDGET_SIZES)
            return (reported?.takeIf { it.isNotEmpty() } ?: FALLBACK_SIZES).distinct().take(MAX_SIZES)
        }
        val portrait = context.resources.configuration.orientation != Configuration.ORIENTATION_LANDSCAPE
        val minW = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH) ?: 0
        val maxW = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH) ?: 0
        val minH = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT) ?: 0
        val maxH = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT) ?: 0
        val width = (if (portrait) minW else maxW).takeIf { it > 0 } ?: DEFAULT_WIDTH_DP
        val height = (if (portrait) maxH else minH).takeIf { it > 0 } ?: DEFAULT_HEIGHT_DP
        return listOf(SizeF(width.toFloat(), height.toFloat()))
    }

    private fun build(context: Context, content: WaterWidgetContent, fit: WaterFit, press: PendingIntent?): RemoteViews {
        val narrow = fit.layout == WaterLayout.NARROW
        val views = RemoteViews(
            context.packageName,
            if (narrow) R.layout.quick_hydration_widget_narrow else R.layout.quick_hydration_widget,
        )
        val display = context.resources.displayMetrics
        val density = display.density
        // Text in dp at the scale of this render (F4): a launcher that
        // re-inflates these views after a text-scale change keeps the
        // measured fit (it never clips) until the next render, which fits
        // the new scale. Converted as the metrics measured it (Android 14+
        // scales large text non-linearly).
        fun textDp(sp: Float) = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, sp, display) / density
        val h = (fit.style.paddingH * density).roundToInt()
        val v = (fit.style.paddingV * density).roundToInt()
        views.setViewPadding(R.id.water_root, h, v, h, v)
        views.setViewVisibility(R.id.water_mark, if (fit.style.showMark) View.VISIBLE else View.GONE)
        views.setTextViewTextSize(R.id.water_label, TypedValue.COMPLEX_UNIT_DIP, textDp(fit.style.labelSp))

        // The status: beside "Water" (narrow, when it fits) or on its own row.
        val inline = narrow && fit.statusInline
        if (narrow) {
            views.setTextViewText(R.id.water_status_inline, if (inline) fit.status else "")
            views.setTextViewTextSize(R.id.water_status_inline, TypedValue.COMPLEX_UNIT_DIP, textDp(fit.style.statusSp))
            views.setViewVisibility(R.id.water_status_inline, if (inline) View.VISIBLE else View.GONE)
        }
        views.setTextViewText(R.id.water_status, if (inline) "" else fit.status)
        views.setTextViewTextSize(R.id.water_status, TypedValue.COMPLEX_UNIT_DIP, textDp(fit.style.statusSp))
        views.setInt(R.id.water_status, "setMaxLines", fit.statusLines)
        views.setViewVisibility(R.id.water_status, if (inline) View.GONE else View.VISIBLE)

        // The date: in its slot (beside "Water", or beside the button), or on its own row.
        val date = fit.date ?: ""
        views.setTextViewText(R.id.water_date, if (fit.dateInline) date else "")
        views.setTextViewTextSize(R.id.water_date, TypedValue.COMPLEX_UNIT_DIP, textDp(fit.style.dateSp))
        views.setViewVisibility(R.id.water_date, if (fit.dateInline && date.isNotEmpty()) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.water_date_below, if (fit.dateInline) "" else date)
        views.setTextViewTextSize(R.id.water_date_below, TypedValue.COMPLEX_UNIT_DIP, textDp(fit.style.dateSp))
        views.setViewVisibility(R.id.water_date_below, if (!fit.dateInline && date.isNotEmpty()) View.VISIBLE else View.GONE)

        // The bar: decoration. In the narrow layout an invisible bar keeps the button at the end.
        val value = content.value
        val target = content.target
        val hidden = if (narrow) View.INVISIBLE else View.GONE
        if (fit.showBar && value != null && target != null && target > 0) {
            views.setProgressBar(R.id.water_bar, target, value.coerceIn(0, target), false)
            views.setViewVisibility(R.id.water_bar, View.VISIBLE)
        } else {
            views.setViewVisibility(R.id.water_bar, hidden)
        }

        val action = content.action
        val showButton = fit.showButton && press != null && action != null
        if (showButton) {
            views.setTextViewTextSize(R.id.water_button, TypedValue.COMPLEX_UNIT_DIP, textDp(fit.style.buttonSp))
            views.setContentDescription(R.id.water_button, action!!.description)
            views.setOnClickPendingIntent(R.id.water_button, press!!)
            views.setViewVisibility(R.id.water_button, View.VISIBLE)
        } else {
            views.setViewVisibility(R.id.water_button, View.GONE)
        }
        if (narrow) {
            val bottomEmpty = !showButton && !(fit.dateInline && date.isNotEmpty())
            views.setViewVisibility(R.id.water_bottom, if (bottomEmpty) View.GONE else View.VISIBLE)
        }

        // The rest of the widget opens NextRep, the way its launcher icon does.
        views.setContentDescription(R.id.water_root, content.description)
        views.setOnClickPendingIntent(R.id.water_root, ArcProgressRenderer.openApp(context))
        return views
    }
}
