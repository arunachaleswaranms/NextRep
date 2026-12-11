package com.nextrep.nextrep.widget

import java.time.LocalDate

/** The widget states of ANDROID_WIDGET_SPEC § 4.3. */
internal enum class ArcWidgetState {
    ACTIVE,
    PAUSE_SCHEDULED,

    /** A challenge date the active arc doesn't participate in (a clock moved back before joining). */
    NOT_PARTICIPATING,
    PAUSED,
    NOT_STARTED,
    COMPLETED,
    ENDED,
    SETUP,
    NO_ARC,
    STALE,
    UNAVAILABLE,

    /** A command marker exists (any date): today's count is withheld. */
    UNCERTAIN,
    NEEDS_UPDATE,
}

/**
 * What one render shows, in words. Every number comes from the snapshot
 * entry for the device's date; nothing is computed here except the share
 * of the Arc a progress bar draws (the entry's day number over its total,
 * spec § 4.1) and the date's text.
 */
internal data class ArcWidgetContent(
    val state: ArcWidgetState,
    /** The main line: the canonical day title, or the state's message. */
    val title: String,
    /**
     * [title] where space is short: the same words with "Day 18 of 92"
     * written "Day 18/92" (only when those are the entry's own numbers).
     * Never another meaning.
     */
    val titleCompact: String = title,
    /** The habits line ("4 of 6 habits today") or the state's guidance. */
    val detail: String?,
    /** [detail] a little shorter: "4/6 habits today". */
    val detailMid: String? = detail,
    /** [detail] at its shortest: "4/6 habits". */
    val detailShort: String? = detailMid,
    /**
     * Whether [detail] is essential: today's counts, or the message that
     * replaces them while they are uncertain. Essential rows are never
     * dropped for a decoration; guidance ("Resume in NextRep") is optional.
     */
    val detailEssential: Boolean = false,
    /** "Minimum Day", "Perfect Day ✓", "Pause starts tomorrow", joined. */
    val badge: String?,
    /** "Tue 8 Dec", or "Last updated Tue 1 Dec" when stale; null without data. */
    val dateLabel: String?,
    /** [dateLabel] where space is short: "8 Dec", or "Updated 1 Dec" when stale. */
    val dateShort: String? = dateLabel,
    /**
     * The last-resort forms (ArcWidgetSizing's final compact fallback),
     * roomiest first: a short state label over the date, used only where
     * none of the forms above fits at the device's text scale.
     */
    val fallbacks: List<ArcFallback> = emptyList(),
    /** 0..100 for the Arc bar and "20% of Arc"; null when no bar applies. */
    val arcPercent: Int?,
    val habitsDone: Int?,
    val habitsTotal: Int?,
    /**
     * The spoken summary when every row fits. A render speaks
     * [ArcWidgetPresenter.spoken] instead: exactly the rows it shows.
     */
    val contentDescription: String,
) {
    val arcPercentLabel get() = arcPercent?.let { "$it% of Arc" }
}

/**
 * One last-resort form of a render (13E2 compact closure): a bold [title]
 * row and a [date] row, each shown whole or the form isn't used. The
 * spoken summary is never shortened with it.
 */
internal data class ArcFallback(
    val title: String?,
    val date: String?,
    /**
     * Whether this form still shows what its state must show (docs/PHASE_13E2.md
     * § 33): a state's label and its date, or an undated state's action.
     * False when it gives one of them up, or the Arc day, or today's
     * counts: the render is then recorded as incomplete.
     */
    val keepsEssentials: Boolean,
)

internal object ArcWidgetPresenter {
    const val BRAND = "NextRep"
    const val OPEN = "Open NextRep"
    const val OPEN_TO_UPDATE = "Open NextRep to update"
    const val NEEDS_UPDATE = "Open NextRep to finish updating"

    // The same messages where a size at a large text scale can't hold them
    // (13E2 review, F1; owner decision E2-G2): the action and the state
    // kept, in fewer words. Used only when every roomier form fails.
    const val OPEN_APP_TO_UPDATE = "Open app to update"
    const val OPEN_APP = "Open app"
    const val OUT_OF_DATE = "Out of date"
    const val OPEN_APP_TO_FINISH = "Open app to finish updating"
    const val NO_ARC = "Start your Winter Arc"
    const val SETUP = "Your setup is saved"
    const val SETUP_HINT = "Open NextRep to start"
    const val PAUSED_HINT = "Resume in NextRep"
    const val ENDED_HINT = "Open NextRep to start again"
    const val PAUSE_TOMORROW = "Pause starts tomorrow"
    const val MINIMUM_DAY = "Minimum Day"
    const val PERFECT_DAY = "Perfect Day ✓"

    // The final compact fallback's state labels (13E2 compact closure,
    // pending the owner's copy approval): each says the same state as the
    // full message, in fewer words, and only where no fuller form fits.
    const val PAUSED = "Paused"
    const val SETUP_SAVED = "Setup saved"
    const val NOT_STARTED = "Not started"
    const val NO_ARC_YET = "No Arc yet"
    const val NO_ARC_SHORT = "No Arc"
    const val ARC_COMPLETE = "Arc complete"
    const val COMPLETED = "Completed"
    const val ENDED_EARLY = "Ended early"
    const val ENDED = "Ended"

    /** The action alone, below every real placement (the declared 110 × 40 dp minimum at large text). */
    const val OPEN_WORD = "Open"

    fun present(read: SnapshotRead, marker: MarkerState, today: LocalDate): ArcWidgetContent {
        val snapshot = when (read) {
            is SnapshotRead.Valid -> read.snapshot
            else -> return message(ArcWidgetState.UNAVAILABLE, OPEN, null, null)
                .copy(fallbacks = actions(OPEN_APP))
        }
        if (snapshot.needsUpdate) {
            return message(ArcWidgetState.NEEDS_UPDATE, NEEDS_UPDATE, null, null, compact = OPEN_APP_TO_FINISH)
                .copy(fallbacks = actions(OPEN_APP_TO_UPDATE, OPEN_APP))
        }
        // Stale: never a count, and a date that always says "updated", so it
        // can't be taken for today's.
        val stale = message(
            ArcWidgetState.STALE,
            OPEN_TO_UPDATE,
            null,
            "Last updated ${ArcDates.short(snapshot.generatedOn)}",
            compact = OUT_OF_DATE,
        ).copy(
            dateShort = "Updated ${ArcDates.dayMonth(snapshot.generatedOn)}",
            // "Out of date" over the bare date of the last update: the
            // label says the date isn't today's. Never the bare date alone.
            fallbacks = listOf(
                ArcFallback(OUT_OF_DATE, ArcDates.dayMonth(snapshot.generatedOn), keepsEssentials = true),
                ArcFallback(OUT_OF_DATE, null, keepsEssentials = false),
            ) + actions(OPEN_APP).map { it.copy(keepsEssentials = false) },
        )
        when (snapshot.home) {
            ArcSnapshot.Home.NONE -> return if (snapshot.covers(today)) {
                dated(ArcWidgetState.NO_ARC, NO_ARC, null, today, labels = listOf(NO_ARC_YET, NO_ARC_SHORT))
            } else {
                stale
            }
            ArcSnapshot.Home.SETUP -> return if (snapshot.covers(today)) {
                dated(ArcWidgetState.SETUP, SETUP, SETUP_HINT, today, labels = listOf(SETUP_SAVED, NOT_STARTED))
            } else {
                stale
            }
            else -> Unit
        }
        // Today's entry by its date: never the first entry, never an
        // earlier render's "today". None → stale (rollback before
        // generatedOn, past the horizon, a time zone change).
        val day = snapshot.entryFor(today) ?: return stale
        val date = day.date
        val arcPercent = if (day.dayNumber >= 1) percent(day.dayNumber, day.totalDays) else null
        val compact = compactTitle(day)
        return when (day.state) {
            ArcSnapshot.State.IN_PROGRESS -> when {
                day.hasCounts && marker.makesTodayUncertain -> counted(day, date, arcPercent, uncertain = true)
                day.hasCounts -> counted(day, date, arcPercent, uncertain = false)
                snapshot.home == ArcSnapshot.Home.ENDED ->
                    dated(ArcWidgetState.ENDED, day.title, ENDED_HINT, date, compact = compact, labels = ENDED_LABELS)
                snapshot.home == ArcSnapshot.Home.COMPLETED ->
                    dated(ArcWidgetState.COMPLETED, day.title, null, date, arcPercent, compact, COMPLETED_LABELS)
                // Its title is the day itself; no other label says more.
                else -> dated(ArcWidgetState.NOT_PARTICIPATING, day.title, OPEN, date, arcPercent, compact, listOf(compact), isDay = true)
            }
            ArcSnapshot.State.PAUSED -> dated(ArcWidgetState.PAUSED, day.title, PAUSED_HINT, date, arcPercent, compact, listOf(PAUSED))
            ArcSnapshot.State.NOT_STARTED ->
                dated(ArcWidgetState.NOT_STARTED, day.title, null, date, compact = compact, labels = listOf(NOT_STARTED))
            ArcSnapshot.State.FINISHED -> dated(ArcWidgetState.COMPLETED, day.title, null, date, arcPercent, compact, COMPLETED_LABELS)
            ArcSnapshot.State.ENDED -> dated(ArcWidgetState.ENDED, day.title, ENDED_HINT, date, compact = compact, labels = ENDED_LABELS)
        }
    }

    /**
     * The canonical title with its "Day N of T" written "Day N/T", when
     * N and T are the entry's own day number and total: "Day 18/92",
     * "Paused after Day 18/92", "Ended early · Day 40/92". Any other title
     * is kept as it is. A change of notation, never of meaning.
     */
    fun compactTitle(day: ArcSnapshot.Day): String {
        val words = "Day ${day.dayNumber} of ${day.totalDays}"
        return if (day.dayNumber >= 1 && day.title.contains(words)) {
            day.title.replace(words, "Day ${day.dayNumber}/${day.totalDays}")
        } else {
            day.title
        }
    }

    private fun counted(day: ArcSnapshot.Day, date: LocalDate, arcPercent: Int?, uncertain: Boolean): ArcWidgetContent {
        val done = day.habitsDone!!
        val total = day.habitsTotal!!
        val badges = buildList {
            // A Perfect or Minimum Day claim depends on the count: withheld
            // while it is uncertain. The scheduled pause doesn't.
            if (!uncertain && day.perfect == true) add(PERFECT_DAY)
            if (!uncertain && day.minimumDay == true) add(MINIMUM_DAY)
            if (day.pauseScheduled) add(PAUSE_TOMORROW)
        }
        val state = when {
            uncertain -> ArcWidgetState.UNCERTAIN
            day.pauseScheduled -> ArcWidgetState.PAUSE_SCHEDULED
            else -> ArcWidgetState.ACTIVE
        }
        val detail = when {
            uncertain -> OPEN_TO_UPDATE
            total == 0 -> "No habits today"
            else -> "$done of $total habits today"
        }
        val mid = when {
            uncertain -> OPEN_APP_TO_UPDATE
            total == 0 -> "No habits today"
            else -> "$done/$total habits today"
        }
        val short = when {
            uncertain -> OPEN_APP
            total == 0 -> "No habits"
            else -> "$done/$total habits"
        }
        val badge = badges.joinToString(" · ").ifEmpty { null }
        val dateLabel = ArcDates.short(date)
        val dateShort = ArcDates.dayMonth(date)
        // Where the counts can't be drawn beside the day and the date, the
        // count is given up first (incomplete, never a guess); while it is
        // uncertain, the action takes the day's place.
        val dayForms = labelled(dateLabel, dateShort, listOf(compactTitle(day)), keeps = false, isDay = true)
        val fallbacks = if (uncertain) {
            listOf(dateLabel, dateShort).map { ArcFallback(OPEN_APP, it, keepsEssentials = false) } + dayForms
        } else {
            dayForms
        }
        return ArcWidgetContent(
            state = state,
            title = day.title,
            titleCompact = compactTitle(day),
            detail = detail,
            detailMid = mid,
            detailShort = short,
            detailEssential = true,
            badge = badge,
            dateLabel = dateLabel,
            dateShort = dateShort,
            fallbacks = fallbacks,
            arcPercent = arcPercent,
            habitsDone = if (uncertain) null else done,
            habitsTotal = if (uncertain) null else total,
            contentDescription = describe(day.title, dateLabel, arcPercent, detail, badge),
        )
    }

    private val ENDED_LABELS = listOf(ENDED_EARLY, ENDED)
    private val COMPLETED_LABELS = listOf(ARC_COMPLETE, COMPLETED)

    /** A state's message, dated [date], with its last-resort [labels] (roomiest first). */
    private fun dated(
        state: ArcWidgetState,
        title: String,
        detail: String?,
        date: LocalDate,
        arcPercent: Int? = null,
        compact: String = title,
        labels: List<String>,
        isDay: Boolean = false,
    ): ArcWidgetContent {
        val dateLabel = ArcDates.short(date)
        val dateShort = ArcDates.dayMonth(date)
        return message(state, title, detail, dateLabel, arcPercent, compact)
            .copy(dateShort = dateShort, fallbacks = labelled(dateLabel, dateShort, labels, isDay = isDay))
    }

    /**
     * Each label over the date (the full date first, then "8 Dec"); then,
     * for a one-row size, each state label alone (never only a date while
     * a label fits); then the short date alone. A label over the date
     * [keeps] the state's essentials, except where the label is the day of
     * a counted state (the counts are left out). A day ([isDay]) is never
     * shown without its date: on one row the date comes first (F1).
     */
    private fun labelled(
        date: String,
        dateShort: String,
        labels: List<String>,
        keeps: Boolean = true,
        isDay: Boolean = false,
    ): List<ArcFallback> =
        listOf(date, dateShort).flatMap { d -> labels.map { ArcFallback(it, d, keepsEssentials = keeps) } } +
            (if (isDay) emptyList() else labels.map { ArcFallback(it, null, keepsEssentials = false) }) +
            ArcFallback(null, dateShort, keepsEssentials = false)

    /** An undated state's action, shortest last ("Open" only below every real placement). */
    private fun actions(vararg actions: String): List<ArcFallback> =
        actions.map { ArcFallback(it, null, keepsEssentials = true) } + ArcFallback(OPEN_WORD, null, keepsEssentials = false)

    private fun message(
        state: ArcWidgetState,
        title: String,
        detail: String?,
        dateLabel: String?,
        arcPercent: Int? = null,
        compact: String = title,
    ) = ArcWidgetContent(
        state = state,
        title = title,
        titleCompact = compact,
        detail = detail,
        badge = null,
        dateLabel = dateLabel,
        arcPercent = arcPercent,
        habitsDone = null,
        habitsTotal = null,
        contentDescription = describe(title, dateLabel, arcPercent, detail, null),
    )

    /**
     * What a render of [content] fitted as [fit] says: the essentials
     * always (title, date and detail, even when very large text leaves no
     * room to draw the detail); the Arc share only while its bar is
     * shown and the badge only while it is shown.
     */
    fun spoken(content: ArcWidgetContent, fit: ArcFit): String = describe(
        content.title,
        content.dateLabel,
        content.arcPercent.takeIf { fit.showArcBar },
        content.detail,
        content.badge.takeIf { fit.showBadge },
    )

    /** "NextRep. Tue 8 Dec. Day 18 of 92. 20% of Arc. 4 of 6 habits today. Minimum Day." */
    private fun describe(title: String, date: String?, arcPercent: Int?, detail: String?, badge: String?): String =
        listOfNotNull(
            BRAND,
            date,
            title,
            arcPercent?.let { "$it% of Arc" },
            detail,
            badge?.replace(" ✓", "")?.replace(" · ", ". "),
        ).joinToString(". ", postfix = ".")

    /** The share of the Arc a progress bar draws: day N of the total, rounded. */
    fun percent(dayNumber: Int, totalDays: Int): Int =
        ((dayNumber.coerceIn(0, totalDays) * 100 + totalDays / 2) / totalDays).coerceIn(0, 100)
}

/** "Tue 8 Dec", in English like the rest of NextRep, whatever the device locale. */
internal object ArcDates {
    private val DAYS = arrayOf("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")
    private val MONTHS = arrayOf("Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec")

    fun short(date: LocalDate): String =
        "${DAYS[date.dayOfWeek.value - 1]} ${date.dayOfMonth} ${MONTHS[date.monthValue - 1]}"

    /** "1 Dec". */
    fun dayMonth(date: LocalDate): String = "${date.dayOfMonth} ${MONTHS[date.monthValue - 1]}"
}
