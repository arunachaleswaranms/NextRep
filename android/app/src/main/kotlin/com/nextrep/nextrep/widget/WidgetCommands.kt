package com.nextrep.nextrep.widget

import java.security.SecureRandom
import java.time.LocalDate
import java.time.format.DateTimeParseException

/** How a command's transaction ended, as Dart established it (ANDROID_WIDGET_SPEC § 6.6, H11). */
internal enum class CommandOutcome(val wire: String) {
    /** One glass committed. */
    COMMITTED("committed"),

    /** Refused inside the service before any write (a rule, the render version, the goal). */
    REFUSED("refused"),

    /** An error established as happening before the transaction's first write. */
    FAILED_BEFORE_WRITE("failedBeforeWrite"),

    /** Anything else: a write may have been issued. */
    UNKNOWN("unknown"),
}

/** Dart's reply to `runCommand`. */
internal sealed class CommandReply {
    data class Done(val outcome: CommandOutcome, val reason: String) : CommandReply()

    /** Dart never ran the command: no container (H9 kept the database closed) or no handler. */
    object NotReady : CommandReply()

    /**
     * No usable reply after Dart may have run it: unknown.
     *
     * [engineGone]: the engine was destroyed while the job waited (no reply
     * came). Nothing in this process can then show that the transaction
     * has ended, so its marker is never recovered in this process (F3).
     * Otherwise Dart did reply (an error, or a reply that doesn't parse):
     * its handler answers only after awaiting the command, so the
     * transaction has ended either way.
     */
    data class Lost(val reason: String, val engineGone: Boolean = false) : CommandReply()
}

/**
 * The engine side of a command job (13E3), on the engine-scoped
 * [WidgetChannel]. Every call blocks the **coordinator's** thread, never
 * the main thread.
 */
internal interface CommandHost {
    /** Whether commands can run: Dart's `hostReady`, waited for up to [timeoutMs]. */
    fun awaitHost(timeoutMs: Long): HostStatus

    /**
     * Runs one command in Dart. Waits [softTimeoutMs], calls
     * [onSoftTimeout] once, then waits for the reply without a limit (or
     * until the engine goes away).
     */
    fun runCommand(args: Map<String, Any>, softTimeoutMs: Long, onSoftTimeout: () -> Unit): CommandReply

    /** H10 steps 6–7 in Dart (reminder reconcile, Today's re-read): best effort, not awaited. */
    fun afterCommand(outcome: String)
}

/**
 * Render tokens (S3, ANDROID_WIDGET_SPEC § 5.2): 128 bits from
 * [SecureRandom], written as 22 base64url characters without padding.
 * Only the coordinator calls this (M1). Local encoding: `java.util.Base64`
 * needs API 26 and the app supports 24.
 */
internal object RenderTokens {
    private val random = SecureRandom()
    private const val ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
    val PATTERN = Regex("^[A-Za-z0-9_-]{22}$")

    fun next(): String = encode(ByteArray(16).also(random::nextBytes))

    /** base64url without padding. */
    fun encode(bytes: ByteArray): String {
        val out = StringBuilder((bytes.size * 4 + 2) / 3)
        var i = 0
        while (i + 3 <= bytes.size) {
            val n = (bytes[i].toInt() and 0xff shl 16) or (bytes[i + 1].toInt() and 0xff shl 8) or (bytes[i + 2].toInt() and 0xff)
            out.append(ALPHABET[n ushr 18 and 63]).append(ALPHABET[n ushr 12 and 63])
                .append(ALPHABET[n ushr 6 and 63]).append(ALPHABET[n and 63])
            i += 3
        }
        when (bytes.size - i) {
            1 -> {
                val n = bytes[i].toInt() and 0xff shl 16
                out.append(ALPHABET[n ushr 18 and 63]).append(ALPHABET[n ushr 12 and 63])
            }
            2 -> {
                val n = (bytes[i].toInt() and 0xff shl 16) or (bytes[i + 1].toInt() and 0xff shl 8)
                out.append(ALPHABET[n ushr 18 and 63]).append(ALPHABET[n ushr 12 and 63]).append(ALPHABET[n ushr 6 and 63])
            }
        }
        return out.toString()
    }

    /** A job's id for its marker: 64 random bits, hex. Never data. */
    fun jobId(): String = java.lang.Long.toHexString(random.nextLong())
}

/**
 * One "+1" as its render's PendingIntent carried it (H1): the ids and date
 * of the render, its render version and its token. Preconditions only;
 * nothing here is a value to write.
 */
internal data class WidgetCommand(
    val widgetId: Int,
    val sessionId: Long,
    val date: LocalDate,
    val value: Int,
    val stamp: Long,
    val renderToken: String,
) {
    /** What Dart's `runCommand` receives (the widget id and the token stay in Kotlin). */
    fun toArgs(): Map<String, Any> = mapOf(
        "sessionId" to sessionId,
        "date" to date.toString(),
        "value" to value,
        "stamp" to stamp,
    )

    companion object {
        const val EXTRA_WIDGET_ID = "widgetId"
        const val EXTRA_SESSION_ID = "sessionId"
        const val EXTRA_DATE = "date"
        const val EXTRA_VALUE = "value"
        const val EXTRA_STAMP = "stamp"
        const val EXTRA_TOKEN = "renderToken"
        val EXTRAS = setOf(EXTRA_WIDGET_ID, EXTRA_SESSION_ID, EXTRA_DATE, EXTRA_VALUE, EXTRA_STAMP, EXTRA_TOKEN)
        private val ISO_DATE = Regex("^\\d{4}-\\d{2}-\\d{2}$")
        private const val MAX_VALUE = 100_000

        /**
         * H2: every extra present, with its exact type and range, and no
         * other extra; null otherwise (the command is dropped).
         */
        fun parse(keys: Set<String>, extra: (String) -> Any?): WidgetCommand? {
            if (keys != EXTRAS) return null
            val widgetId = extra(EXTRA_WIDGET_ID) as? Int ?: return null
            val sessionId = extra(EXTRA_SESSION_ID) as? Long ?: return null
            val dateText = extra(EXTRA_DATE) as? String ?: return null
            val value = extra(EXTRA_VALUE) as? Int ?: return null
            val stamp = extra(EXTRA_STAMP) as? Long ?: return null
            val token = extra(EXTRA_TOKEN) as? String ?: return null
            if (widgetId <= 0 || sessionId !in 1L..(1L shl 53)) return null
            if (value !in 0..MAX_VALUE || stamp < 0) return null
            if (!RenderTokens.PATTERN.matches(token)) return null
            if (!ISO_DATE.matches(dateText)) return null
            val date = try {
                LocalDate.parse(dateText)
            } catch (e: DateTimeParseException) {
                return null
            }
            return WidgetCommand(widgetId, sessionId, date, value, stamp, token)
        }
    }
}

/**
 * A notice the Quick Hydration widget shows until the next publication with
 * a new token, or until the app's launch or resume has published storage
 * (C4: every notice says "Open NextRep").
 */
internal enum class WaterNotice {
    /** O1 for an error, or O2: "Couldn't log a glass · Open NextRep". */
    FAILED,

    /** O4: "Glass logged · Open NextRep to refresh" (the marker stays). */
    LOGGED_NOT_REFRESHED,
}

/**
 * What the Quick Hydration renders know beyond the files, in this process
 * only: the instances showing "Logging…" (H3) and the current notice.
 * Nothing here survives the process; after a death the marker decides
 * (R-W4).
 */
internal class QuickHydrationState {
    private val logging = mutableSetOf<Int>()

    @Volatile
    var notice: WaterNotice? = null

    fun startLogging(widgetId: Int) = synchronized(logging) { logging += widgetId }

    fun stopLogging(widgetId: Int) = synchronized(logging) { logging -= widgetId }

    fun isLogging(widgetId: Int): Boolean = synchronized(logging) { widgetId in logging }

    fun loggingIds(): Set<Int> = synchronized(logging) { logging.toSet() }
}
