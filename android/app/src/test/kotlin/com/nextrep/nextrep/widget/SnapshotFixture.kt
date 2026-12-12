package com.nextrep.nextrep.widget

import java.time.LocalDate

/**
 * Synthetic snapshots in the exact shape Dart's builder writes
 * (lib/features/arc_widget/arc_widget_snapshot.dart). No real data.
 */
internal object SnapshotFixture {
    private val TOKEN_FIELD = Regex("\"renderToken\":\"[A-Za-z0-9_-]{22}\"")

    /** A published file with its render token (13E3) put back to null: Dart's JSON exactly as built. */
    fun untokenized(text: String): String = text.replace(TOKEN_FIELD, "\"renderToken\":null")

    /** The render token a published file carries, or null. */
    fun tokenOf(text: String): String? =
        TOKEN_FIELD.find(text)?.value?.substringAfter(":")?.trim('"')

    val GENERATED: LocalDate = LocalDate.of(2026, 12, 8)

    data class DaySpec(
        val state: String = "inProgress",
        val title: String = "Day 18 of 92",
        val dayNumber: Int = 18,
        val totalDays: Int = 92,
        val counts: Boolean = true,
        val done: Int = 4,
        val total: Int = 6,
        val minimumDay: Boolean = false,
        val perfect: Boolean = false,
        val pauseScheduled: Boolean = false,
        val water: Boolean = true,
    )

    /** Seven consecutive in-progress dates, day 18…24 of 92, from [generated]. */
    fun activeDays(generated: LocalDate = GENERATED): List<Pair<LocalDate, DaySpec>> =
        (0 until 7).map { i ->
            generated.plusDays(i.toLong()) to DaySpec(title = "Day ${18 + i} of 92", dayNumber = 18 + i)
        }

    fun json(
        home: String = "active",
        generated: LocalDate = GENERATED,
        sessionId: Long? = 7,
        days: List<Pair<LocalDate, DaySpec>> = if (home in setOf("none", "setup")) emptyList() else activeDays(generated),
        renderToken: String? = null,
        blocked: String? = null,
        format: Int = 1,
        waterValue: Int = 3,
        waterStamp: Long = 1765180800,
    ): String {
        val dayJson = days.mapIndexed { i, (date, d) -> day(date, d, firstEntry = i == 0, waterValue, waterStamp) }
        return buildString {
            append("{\"format\":").append(format)
            append(",\"generatedOn\":\"").append(generated).append('"')
            append(",\"sessionId\":").append(sessionId?.toString() ?: "null")
            append(",\"home\":\"").append(home).append('"')
            append(",\"renderToken\":").append(renderToken?.let { "\"$it\"" } ?: "null")
            if (blocked != null) append(",\"blocked\":\"").append(blocked).append('"')
            append(",\"days\":[").append(dayJson.joinToString(",")).append("]}")
        }
    }

    fun day(date: LocalDate, d: DaySpec, firstEntry: Boolean, waterValue: Int = 3, waterStamp: Long = 1765180800): String {
        val counted = d.counts && d.state == "inProgress"
        val water = if (counted && d.water) {
            val value = if (firstEntry) waterValue else 3
            "{\"value\":$value,\"target\":8,\"unit\":\"glasses\",\"reached\":${value >= 8},\"stamp\":${if (firstEntry) "$waterStamp" else "null"}}"
        } else {
            "null"
        }
        return "{\"date\":\"$date\",\"state\":\"${d.state}\",\"title\":\"${d.title}\"," +
            "\"dayNumber\":${d.dayNumber},\"totalDays\":${d.totalDays}," +
            "\"habitsDone\":${if (counted) d.done else "null"},\"habitsTotal\":${if (counted) d.total else "null"}," +
            "\"minimumDay\":${if (counted) d.minimumDay else "null"},\"perfect\":${if (counted) d.perfect else "null"}," +
            "\"pauseScheduled\":${d.pauseScheduled},\"water\":$water}"
    }

    fun valid(json: String): ArcSnapshot {
        val read = ArcSnapshotParser.parse(json.toByteArray())
        check(read is SnapshotRead.Valid) { "fixture refused: $read" }
        return read.snapshot
    }
}
