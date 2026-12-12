package com.nextrep.nextrep.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import java.time.Instant
import java.time.ZonedDateTime

/**
 * One inexact, non-wakeup alarm for both widgets' populations
 * (ANDROID_WIDGET_SPEC § 5.5; Quick Hydration joins it in 13E3): `AlarmManager.set(RTC, …)` at the next
 * local midnight, targeting the provider with an explicit, immutable
 * PendingIntent. No exact-alarm permission, no `RTC_WAKEUP`, no repeating
 * alarm. It only re-renders from the existing snapshot; Android may
 * deliver it late, and every render is dated.
 *
 * Scheduled while at least one instance of either widget is bound (every
 * render reschedules it, replacing the previous one: same request code
 * and intent), cancelled when the last one of both is removed. It targets
 * Arc Progress's provider, which renders both widgets, whether or not an
 * Arc Progress instance is bound.
 */
internal object MidnightAlarm {
    const val ACTION = "com.nextrep.nextrep.widget.action.MIDNIGHT"
    private const val REQUEST_CODE = 1

    /** One second past the next local midnight in [now]'s zone (DST-safe: the first instant of that date). */
    fun next(now: ZonedDateTime): Instant =
        now.toLocalDate().plusDays(1).atStartOfDay(now.zone).toInstant().plusSeconds(1)

    fun schedule(context: Context) {
        val alarms = context.getSystemService(AlarmManager::class.java) ?: return
        alarms.set(AlarmManager.RTC, next(ZonedDateTime.now()).toEpochMilli(), pendingIntent(context))
    }

    fun cancel(context: Context) {
        val alarms = context.getSystemService(AlarmManager::class.java) ?: return
        alarms.cancel(pendingIntent(context))
    }

    private fun pendingIntent(context: Context): PendingIntent = PendingIntent.getBroadcast(
        context,
        REQUEST_CODE,
        Intent(context, ArcProgressWidgetProvider::class.java).setAction(ACTION),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )
}
