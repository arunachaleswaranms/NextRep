package com.nextrep.nextrep.widget

import java.time.LocalDate
import java.time.format.DateTimeParseException

/**
 * The widget snapshot, format 1, as Dart built it (ANDROID_WIDGET_SPEC § 5.2;
 * `lib/features/arc_widget/arc_widget_snapshot.dart` documents every field).
 *
 * Kotlin computes nothing from it: no Arc day, target, completion, Minimum
 * Day or Perfect Day. It only checks that the file is the contract Dart
 * writes ([ArcSnapshotParser]) and picks the entry whose date is today.
 */
internal data class ArcSnapshot(
    val generatedOn: LocalDate,
    val sessionId: Long?,
    val home: Home,
    /** H9's withdrawn snapshot (Phase 13E3 writes it; 13E2 only renders it). */
    val needsUpdate: Boolean,
    val days: List<Day>,
    /**
     * The render token the coordinator assigned (13E3, § 5.2): 22
     * base64url characters; empty in H9's withdrawn snapshot; null in a
     * snapshot as Dart built it (before the coordinator assigns one).
     */
    val renderToken: String? = null,
) {
    enum class Home { NONE, SETUP, ACTIVE, COMPLETED, ENDED }

    enum class State { NOT_STARTED, IN_PROGRESS, PAUSED, FINISHED, ENDED }

    data class Day(
        val date: LocalDate,
        val state: State,
        val title: String,
        val dayNumber: Int,
        val totalDays: Int,
        /** Set together, only on a challenge date the active arc participates in. */
        val habitsDone: Int?,
        val habitsTotal: Int?,
        val minimumDay: Boolean?,
        val perfect: Boolean?,
        val pauseScheduled: Boolean,
        val water: Water?,
    ) {
        val hasCounts get() = habitsDone != null && habitsTotal != null
    }

    /** Kept for the Quick Hydration widget (13E3); the Arc widget never shows it. */
    data class Water(val value: Int, val target: Int, val unit: String, val reached: Boolean, val stamp: Long?)

    /** The entry for [today], by date, never by position; null → stale. */
    fun entryFor(today: LocalDate): Day? = days.firstOrNull { it.date == today }

    /** Whether [today] lies in the horizon `generatedOn .. generatedOn + 6`. */
    fun covers(today: LocalDate): Boolean =
        !today.isBefore(generatedOn) && !today.isAfter(generatedOn.plusDays(HORIZON_DAYS - 1L))

    companion object {
        const val FORMAT = 1L
        const val HORIZON_DAYS = 7
        const val MAX_BYTES = 8 * 1024
    }
}

/** Why a snapshot was refused; never shown, never containing file content. */
internal sealed class SnapshotRead {
    object Missing : SnapshotRead()
    data class Invalid(val reason: String) : SnapshotRead()
    data class Valid(val snapshot: ArcSnapshot) : SnapshotRead()
}

/**
 * Defensive validation of the transport contract. It refuses, as
 * **unavailable**, anything Dart's builder doesn't produce: oversized or
 * non-UTF-8 bytes, malformed JSON, another `format`, unknown or missing
 * fields, wrong types, unknown words, invalid or out-of-order dates,
 * duplicates, a broken horizon, counts where the state has none, and
 * numbers out of range. It is not a second progress engine: it never
 * checks that a count, title or Perfect Day is *right*, only that the file
 * is well formed.
 */
internal object ArcSnapshotParser {
    private val DAY_KEYS = setOf(
        "date", "state", "title", "dayNumber", "totalDays", "habitsDone", "habitsTotal",
        "minimumDay", "perfect", "pauseScheduled", "water",
    )
    private val WATER_KEYS = setOf("value", "target", "unit", "reached", "stamp")
    private val TOKEN = Regex("^[A-Za-z0-9_-]{22}$")
    private val ISO_DATE = Regex("^\\d{4}-\\d{2}-\\d{2}$")
    private const val MAX_TITLE = 64
    private const val MAX_DAYS = 400
    private const val MAX_HABITS = 100
    private const val MAX_WATER = 100_000

    private class Refused(message: String) : Exception(message)

    fun parse(bytes: ByteArray?): SnapshotRead {
        if (bytes == null) return SnapshotRead.Missing
        if (bytes.size > ArcSnapshot.MAX_BYTES) return SnapshotRead.Invalid("oversized")
        val text = try {
            Charsets.UTF_8.newDecoder().decode(java.nio.ByteBuffer.wrap(bytes)).toString()
        } catch (e: java.nio.charset.CharacterCodingException) {
            return SnapshotRead.Invalid("not UTF-8")
        }
        val root = try {
            StrictJson.parse(text)
        } catch (e: StrictJson.Malformed) {
            return SnapshotRead.Invalid("malformed")
        }
        return try {
            SnapshotRead.Valid(snapshot(root))
        } catch (e: Refused) {
            SnapshotRead.Invalid(e.message ?: "refused")
        }
    }

    private fun refuse(reason: String): Nothing = throw Refused(reason)

    private fun obj(value: Any?, what: String): Map<String, Any?> {
        @Suppress("UNCHECKED_CAST")
        return value as? Map<String, Any?> ?: refuse("$what is not an object")
    }

    private fun keys(map: Map<String, Any?>, required: Set<String>, optional: Set<String> = emptySet(), what: String) {
        val unknown = map.keys - required - optional
        if (unknown.isNotEmpty()) refuse("$what has unknown fields")
        if (!map.keys.containsAll(required)) refuse("$what lacks fields")
    }

    private fun int(map: Map<String, Any?>, key: String, range: IntRange): Int {
        val v = map[key] as? Long ?: refuse("$key is not an integer")
        if (v !in range.first..range.last) refuse("$key out of range")
        return v.toInt()
    }

    private fun intOrNull(map: Map<String, Any?>, key: String, range: IntRange): Int? =
        if (map[key] == null) null else int(map, key, range)

    private fun bool(map: Map<String, Any?>, key: String): Boolean = map[key] as? Boolean ?: refuse("$key is not a boolean")

    private fun boolOrNull(map: Map<String, Any?>, key: String): Boolean? = if (map[key] == null) null else bool(map, key)

    private fun date(value: Any?, what: String): LocalDate {
        val s = value as? String ?: refuse("$what is not a string")
        if (!ISO_DATE.matches(s)) refuse("$what is not YYYY-MM-DD")
        return try {
            LocalDate.parse(s)
        } catch (e: DateTimeParseException) {
            refuse("$what is not a calendar date")
        }
    }

    private fun snapshot(root: Any?): ArcSnapshot {
        val top = obj(root, "snapshot")
        keys(top, setOf("format", "generatedOn", "sessionId", "home", "renderToken", "days"), setOf("blocked"), "snapshot")
        if (top["format"] != ArcSnapshot.FORMAT) refuse("unsupported format")
        val generatedOn = date(top["generatedOn"], "generatedOn")
        val home = when (top["home"]) {
            "none" -> ArcSnapshot.Home.NONE
            "setup" -> ArcSnapshot.Home.SETUP
            "active" -> ArcSnapshot.Home.ACTIVE
            "completed" -> ArcSnapshot.Home.COMPLETED
            "ended" -> ArcSnapshot.Home.ENDED
            else -> refuse("unknown home")
        }
        val sessionIdRaw = top["sessionId"]
        val sessionId = when (sessionIdRaw) {
            null -> null
            is Long -> if (sessionIdRaw in 1L..(1L shl 53)) sessionIdRaw else refuse("sessionId out of range")
            else -> refuse("sessionId is not an integer")
        }
        val token = top["renderToken"]
        val needsUpdate = when (val blocked = top["blocked"]) {
            null -> {
                if (!top.containsKey("blocked")) false else refuse("blocked is null")
            }
            "needsUpdate" -> true
            else -> refuse("unknown blocked value '${if (blocked is String) "string" else "value"}'")
        }
        when {
            token == null -> Unit
            needsUpdate && token == "" -> Unit
            token is String && TOKEN.matches(token) && !needsUpdate -> Unit
            else -> refuse("bad renderToken")
        }
        val rawDays = top["days"] as? List<*> ?: refuse("days is not an array")
        if (needsUpdate) {
            // H9's withdrawn snapshot: rendered as "Open NextRep to finish
            // updating" whatever it holds; its entries must still be well formed.
            val days = rawDays.mapIndexed { i, d -> day(d, i) }
            return ArcSnapshot(generatedOn, sessionId, home, true, days, token as String?)
        }
        val arcHome = home == ArcSnapshot.Home.ACTIVE || home == ArcSnapshot.Home.COMPLETED || home == ArcSnapshot.Home.ENDED
        if (arcHome) {
            if (sessionId == null) refuse("an Arc home needs a sessionId")
            if (rawDays.size != ArcSnapshot.HORIZON_DAYS) refuse("horizon is not ${ArcSnapshot.HORIZON_DAYS} dates")
        } else {
            if (sessionId != null) refuse("no Arc home carries a sessionId")
            if (rawDays.isNotEmpty()) refuse("no Arc home has dates")
        }
        val days = rawDays.mapIndexed { i, d -> day(d, i) }
        days.forEachIndexed { i, d ->
            // Consecutive dates from generatedOn: no gap, duplicate or
            // reordering, and the first entry is the generation date.
            if (d.date != generatedOn.plusDays(i.toLong())) refuse("dates out of order")
            if (i > 0 && d.water?.stamp != null) refuse("a later date carries a Water stamp")
        }
        if (days.isNotEmpty() && days[0].water != null && days[0].water!!.stamp == null) {
            refuse("the generation date's Water has no stamp")
        }
        return ArcSnapshot(generatedOn, sessionId, home, false, days, token as String?)
    }

    private fun day(raw: Any?, index: Int): ArcSnapshot.Day {
        val map = obj(raw, "day $index")
        keys(map, DAY_KEYS, what = "day $index")
        val dateValue = date(map["date"], "day $index date")
        val state = when (map["state"]) {
            "notStarted" -> ArcSnapshot.State.NOT_STARTED
            "inProgress" -> ArcSnapshot.State.IN_PROGRESS
            "paused" -> ArcSnapshot.State.PAUSED
            "finished" -> ArcSnapshot.State.FINISHED
            "ended" -> ArcSnapshot.State.ENDED
            else -> refuse("unknown state")
        }
        val title = map["title"] as? String ?: refuse("title is not a string")
        if (title.isBlank() || title.length > MAX_TITLE || title.any { it < ' ' }) refuse("bad title")
        val totalDays = int(map, "totalDays", 1..MAX_DAYS)
        val dayNumber = int(map, "dayNumber", 0..totalDays)
        if (state == ArcSnapshot.State.IN_PROGRESS && dayNumber < 1) refuse("a challenge day has no number")
        val done = intOrNull(map, "habitsDone", 0..MAX_HABITS)
        val total = intOrNull(map, "habitsTotal", 0..MAX_HABITS)
        val minimumDay = boolOrNull(map, "minimumDay")
        val perfect = boolOrNull(map, "perfect")
        val counted = listOf(done, total, minimumDay, perfect)
        if (counted.any { it == null } && counted.any { it != null }) refuse("counts partly set")
        if (done != null && total != null) {
            if (state != ArcSnapshot.State.IN_PROGRESS) refuse("counts on a date without a challenge day")
            if (done > total) refuse("more habits done than enabled")
        }
        val pauseScheduled = bool(map, "pauseScheduled")
        val water = map["water"]?.let { water(it, index) }
        if (water != null && done == null) refuse("Water on a date without counts")
        return ArcSnapshot.Day(dateValue, state, title, dayNumber, totalDays, done, total, minimumDay, perfect, pauseScheduled, water)
    }

    private fun water(raw: Any?, index: Int): ArcSnapshot.Water {
        val map = obj(raw, "water $index")
        keys(map, WATER_KEYS, what = "water $index")
        val value = int(map, "value", 0..MAX_WATER)
        val target = int(map, "target", 1..MAX_WATER)
        val unit = map["unit"] as? String ?: refuse("unit is not a string")
        if (unit.isBlank() || unit.length > 16) refuse("bad unit")
        val reached = bool(map, "reached")
        val stamp = when (val s = map["stamp"]) {
            null -> null
            is Long -> if (s >= 0) s else refuse("negative stamp")
            else -> refuse("stamp is not an integer")
        }
        return ArcSnapshot.Water(value, target, unit, reached, stamp)
    }
}
