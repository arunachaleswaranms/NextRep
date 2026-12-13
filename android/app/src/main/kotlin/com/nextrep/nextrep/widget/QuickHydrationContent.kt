package com.nextrep.nextrep.widget

import java.time.LocalDate
import kotlin.math.max

/** What the Quick Hydration widget shows (ANDROID_WIDGET_SPEC § 6.1, § 6.2, § 6.6, § 6.8). */
internal enum class WaterWidgetState {
    /** Today's Water, below its target: "+1 glass" offered (if every § 6.2 condition holds). */
    ACTIVE,

    /** Today is a Minimum Day: the effective target is the minimum. */
    MINIMUM_DAY,

    /** At or above the effective target: no "+1". */
    GOAL_REACHED,

    /** Today's entry of a snapshot generated on another date: display only (13E1, condition B). */
    DISPLAY_ONLY,

    /** The tapped instance, while its command is queued or running, up to the soft deadline. */
    LOGGING,

    /** A marker exists (O6, M7): no count, no "+1". */
    UNCERTAIN,

    /** O2: a failure established before the first write. */
    FAILED,

    /** O4: committed, but the publish after it failed. */
    LOGGED_NOT_REFRESHED,

    /** H9's withdrawn snapshot. */
    NEEDS_UPDATE,

    /** Water absent from the Arc, or off today. */
    WATER_OFF,
    STALE,
    NO_ARC,
    SETUP,
    NOT_PARTICIPATING,
    PAUSED,
    NOT_STARTED,
    COMPLETED,
    ENDED,

    /** No snapshot, or one that isn't the contract. */
    UNAVAILABLE,
}

/**
 * What a "+1 glass" of one render carries (§ 6.5, H1): the render's
 * session, generation date, today's render version and its token. The
 * instance id is added per instance ([command]).
 */
internal data class WaterAction(
    val sessionId: Long,
    val date: LocalDate,
    val value: Int,
    val stamp: Long,
    val renderToken: String,
    /** TalkBack's label for the button: "Log one glass of water, 3 of 8 today". */
    val description: String,
) {
    fun command(widgetId: Int) = WidgetCommand(widgetId, sessionId, date, value, stamp, renderToken)
}

/**
 * One render of the Quick Hydration widget, before fitting it to a size.
 * Every word is fixed or a number: never a habit title, an Arc title, a
 * token, a stamp or an id.
 */
internal data class WaterWidgetContent(
    val state: WaterWidgetState,
    /** The status line, from its fullest wording to its most compact. Never empty. */
    val status: List<String>,
    /** The status as TalkBack reads it ("3 of 8 glasses today"). */
    val spokenStatus: String,
    /** "Tue 8 Dec", or "Updated 7 Dec" for a stale render; null where no date applies. */
    val date: String?,
    val dateShort: String?,
    val spokenDate: String?,
    /** Today's stored value and effective target, for the bar; null where no count is shown. */
    val value: Int? = null,
    val target: Int? = null,
    /** The "+1 glass" button; null hides it. */
    val action: WaterAction? = null,
) {
    /** One spoken summary of the widget (the area that opens NextRep). */
    val description: String
        get() = listOfNotNull(QuickHydrationPresenter.SPOKEN_NAME, spokenDate, spokenStatus)
            .joinToString(". ", postfix = ".") { it.removeSuffix(".") }
}

/**
 * Picks what the Quick Hydration widget shows from the snapshot, the
 * marker, the process's notice and whether this instance is logging.
 * Kotlin computes no progress: the value, the effective target, Minimum
 * Day and "reached" are Dart's, from storage.
 *
 * "+1 glass" ([WaterWidgetContent.action]) only when every § 6.2 / prompt
 * § 9 condition holds: a valid snapshot, not withdrawn (H9), generated
 * today, with an entry for today, the home Arc active, today a challenge
 * date the Arc participates in (counted), Water on today, today's Water
 * stamped, a valid token, no marker, and the value below the target. This
 * decides only what is drawn: the receiver and the coordinator check
 * every command again from durable state (H2, H10), and the transaction
 * checks it again (H7, H8).
 */
internal object QuickHydrationPresenter {
    const val LABEL = "Water"
    const val BUTTON = "+1 glass"
    const val SPOKEN_NAME = "NextRep Water"

    const val WATER_OFF = "Water isn't in today's habits"
    const val UNCERTAIN = "Open NextRep to check today's Water"
    const val LOGGED_NOT_REFRESHED = "Glass logged · Open NextRep to refresh"
    const val FAILED = "Couldn't log a glass · Open NextRep"
    const val NEEDS_UPDATE = "Open NextRep to finish updating"
    const val LOGGING = "Logging…"
    const val OPEN = "Open NextRep"
    const val STALE = "Open NextRep to update"
    const val NO_ARC = "No Arc yet · Open NextRep"
    const val SETUP = "Setup saved · Open NextRep"
    const val PAUSED = "Arc paused today"
    const val NOT_STARTED = "Arc not started"
    const val COMPLETED = "Arc complete"
    const val ENDED = "Arc ended"
    const val GOAL_REACHED = "Goal reached"
    const val MINIMUM_DAY = "Minimum Day"

    private val TOKEN = Regex("^[A-Za-z0-9_-]{22}$")

    fun present(
        read: SnapshotRead,
        marker: MarkerState,
        today: LocalDate,
        notice: WaterNotice?,
        logging: Boolean,
    ): WaterWidgetContent {
        val snapshot = (read as? SnapshotRead.Valid)?.snapshot
            ?: return message(WaterWidgetState.UNAVAILABLE, OPEN, null)
        if (snapshot.needsUpdate) return message(WaterWidgetState.NEEDS_UPDATE, NEEDS_UPDATE, null)
        val generatedToday = snapshot.generatedOn == today
        // The tapped instance until its job ends or passes the soft deadline.
        // Never a count: the outcome isn't known yet.
        if (logging) return message(WaterWidgetState.LOGGING, LOGGING, today)
        if (generatedToday && notice == WaterNotice.LOGGED_NOT_REFRESHED) {
            return message(WaterWidgetState.LOGGED_NOT_REFRESHED, LOGGED_NOT_REFRESHED, today)
        }
        val stale = WaterWidgetContent(
            state = WaterWidgetState.STALE,
            status = listOf(STALE),
            spokenStatus = STALE,
            date = "Updated ${ArcDates.dayMonth(snapshot.generatedOn)}",
            dateShort = "Updated ${ArcDates.dayMonth(snapshot.generatedOn)}",
            spokenDate = "Last updated ${ArcDates.short(snapshot.generatedOn)}",
        )
        when (snapshot.home) {
            ArcSnapshot.Home.NONE ->
                return if (snapshot.covers(today)) message(WaterWidgetState.NO_ARC, NO_ARC, today) else stale
            ArcSnapshot.Home.SETUP ->
                return if (snapshot.covers(today)) message(WaterWidgetState.SETUP, SETUP, today) else stale
            else -> Unit
        }
        val day = snapshot.entryFor(today) ?: return stale
        when (day.state) {
            ArcSnapshot.State.IN_PROGRESS -> if (!day.hasCounts) {
                return when (snapshot.home) {
                    ArcSnapshot.Home.ENDED -> message(WaterWidgetState.ENDED, ENDED, today)
                    ArcSnapshot.Home.COMPLETED -> message(WaterWidgetState.COMPLETED, COMPLETED, today)
                    else -> message(WaterWidgetState.NOT_PARTICIPATING, OPEN, today)
                }
            }
            ArcSnapshot.State.PAUSED -> return message(WaterWidgetState.PAUSED, PAUSED, today)
            ArcSnapshot.State.NOT_STARTED -> return message(WaterWidgetState.NOT_STARTED, NOT_STARTED, today)
            ArcSnapshot.State.FINISHED -> return message(WaterWidgetState.COMPLETED, COMPLETED, today)
            ArcSnapshot.State.ENDED -> return message(WaterWidgetState.ENDED, ENDED, today)
        }
        val water = day.water ?: return message(WaterWidgetState.WATER_OFF, WATER_OFF, today)
        // Any marker, whatever its date (13E1): today's Water is uncertain.
        if (marker.makesTodayUncertain) return message(WaterWidgetState.UNCERTAIN, UNCERTAIN, today)
        if (generatedToday && notice == WaterNotice.FAILED) return message(WaterWidgetState.FAILED, FAILED, today)
        return counted(snapshot, day, water, today, generatedToday)
    }

    private fun counted(
        snapshot: ArcSnapshot,
        day: ArcSnapshot.Day,
        water: ArcSnapshot.Water,
        today: LocalDate,
        generatedToday: Boolean,
    ): WaterWidgetContent {
        val v = water.value
        val t = water.target
        val reached = water.reached || v >= t
        val minimum = day.minimumDay == true
        // No break inside the count: "3 / 8" is never split across lines.
        val count = "$v\u00A0/\u00A0$t"
        val spokenCount = "$v of $t glasses today"
        // Nor inside a state's words: "Minimum Day" never wraps as "Minimum" / "Day".
        val goal = GOAL_REACHED.replace(' ', '\u00A0')
        val minimumDay = MINIMUM_DAY.replace(' ', '\u00A0')
        val status = when {
            reached && minimum -> listOf("$count · $goal · $minimumDay", "$count · $goal")
            reached -> listOf("$count · $goal")
            minimum -> listOf("$count glasses · $minimumDay", "$count · $minimumDay")
            else -> listOf("$count glasses", count)
        }
        val spoken = listOfNotNull(
            spokenCount,
            GOAL_REACHED.takeIf { reached },
            MINIMUM_DAY.takeIf { minimum },
        ).joinToString(". ")
        val token = snapshot.renderToken
        val stamp = water.stamp
        val action = if (
            generatedToday &&
            snapshot.home == ArcSnapshot.Home.ACTIVE &&
            snapshot.sessionId != null &&
            stamp != null &&
            token != null && TOKEN.matches(token) &&
            !reached
        ) {
            WaterAction(snapshot.sessionId, today, v, stamp, token, "Log one glass of water, $v of $t today")
        } else {
            null
        }
        val state = when {
            reached -> WaterWidgetState.GOAL_REACHED
            !generatedToday -> WaterWidgetState.DISPLAY_ONLY
            minimum -> WaterWidgetState.MINIMUM_DAY
            else -> WaterWidgetState.ACTIVE
        }
        return WaterWidgetContent(
            state = state,
            status = status,
            spokenStatus = spoken,
            date = ArcDates.short(today),
            dateShort = ArcDates.dayMonth(today),
            spokenDate = ArcDates.short(today),
            value = v,
            target = t,
            action = action,
        )
    }

    private fun message(state: WaterWidgetState, text: String, date: LocalDate?) = WaterWidgetContent(
        state = state,
        status = listOf(text),
        spokenStatus = text,
        date = date?.let { ArcDates.short(it) },
        dateShort = date?.let { ArcDates.dayMonth(it) },
        spokenDate = date?.let { ArcDates.short(it) },
    )
}

/** The two layouts (§ 6.1): side by side (about 3–4 × 1 and up) and stacked (about 2 × 1). */
internal enum class WaterLayout {
    /** res/layout/quick_hydration_widget.xml: the information column, and the button at its end. */
    WIDE,

    /** res/layout/quick_hydration_widget_narrow.xml: "Water" and the count on top; the date, the bar and the button below. */
    NARROW,
}

/** One way of drawing the widget, from the roomiest to the most compact. */
internal data class WaterStyle(
    val labelSp: Float,
    val statusSp: Float,
    val dateSp: Float,
    val buttonSp: Float,
    val paddingH: Float,
    val paddingV: Float,
    val showMark: Boolean,
    /** The bar is allowed (it is drawn only where it has room). */
    val showBar: Boolean,
)

/**
 * The widget fitted to one size at the device's text scale. Rows are
 * hidden or reworded, never drawn clipped; the button keeps its 48 × 48 dp
 * target or isn't drawn.
 */
internal data class WaterFit(
    val layout: WaterLayout,
    val style: WaterStyle,
    val status: String,
    val statusLines: Int,
    /** NARROW only: the status on the top row beside "Water". */
    val statusInline: Boolean,
    val date: String?,
    /**
     * The date in its own slot: beside "Water" (WIDE) or beside the button
     * (NARROW). Otherwise on its own row below the status.
     */
    val dateInline: Boolean,
    val showBar: Boolean,
    /** The "+1 glass" button is drawn (the content offers it, and it fits with every essential). */
    val showButton: Boolean,
    /**
     * The content offers "+1" but this size can't draw it with the count,
     * the date and the label at the user's text scale: the read-only
     * fallback (no button; the widget opens NextRep). Pending owner
     * approval (E3-G2): never a shrunken button.
     */
    val actionWithheld: Boolean,
    /** Every essential (label, status, date) is shown in full. False only in the last resort. */
    val complete: Boolean,
)

/**
 * Measured fitting for the two Quick Hydration layouts.
 *
 * At larger text the decoration goes first (the bar, then the mark), then
 * the style tightens, then the wording shortens; the label, the count or
 * the state's words, and the date are kept. The button is never shrunk
 * below 48 × 48 dp and is never drawn without the essentials beside it:
 * where it can't be, the action is withheld (read only) rather than
 * squeezed.
 */
internal object WaterWidgetSizing {
    const val BUTTON_MIN_DP = 48f
    const val BUTTON_PADDING_H_DP = 12f
    const val BUTTON_GAP_DP = 8f
    const val MARK_DP = 22f // 16 dp and its 6 dp margin
    const val GAP_DP = 8f // between a label and what is beside it
    const val ROW_GAP_DP = 2f
    const val BAR_DP = 10f // a 6 dp bar and its 4 dp margin (WIDE)
    const val MIN_BAR_DP = 24f // the shortest bar drawn beside the date and the button (NARROW)
    private const val SLACK = 1.02f
    private const val MAX_STATUS_LINES = 3
    private const val MIN_INFO_DP = 40f

    val STYLES = listOf(
        WaterStyle(15f, 13f, 12f, 14f, 14f, 10f, showMark = true, showBar = true),
        WaterStyle(15f, 13f, 12f, 14f, 14f, 10f, showMark = true, showBar = false),
        WaterStyle(15f, 13f, 12f, 14f, 14f, 10f, showMark = false, showBar = false),
        WaterStyle(14f, 13f, 12f, 14f, 10f, 6f, showMark = false, showBar = false),
        WaterStyle(13f, 12f, 12f, 13f, 8f, 4f, showMark = false, showBar = false),
    )

    fun buttonWidth(m: TextMetrics, sp: Float): Float =
        max(BUTTON_MIN_DP, m.width(QuickHydrationPresenter.BUTTON, sp, true) * SLACK + 2 * BUTTON_PADDING_H_DP)

    fun fit(content: WaterWidgetContent, widthDp: Float, heightDp: Float, m: TextMetrics): WaterFit {
        if (content.action != null) {
            place(content, widthDp, heightDp, m, button = true)?.let { return it }
        }
        place(content, widthDp, heightDp, m, button = false)?.let {
            return it.copy(actionWithheld = content.action != null)
        }
        // Last resort: the most compact style, the shortest wording, the
        // status ellipsized, never blank.
        return WaterFit(
            layout = WaterLayout.WIDE,
            style = STYLES.last(),
            status = content.status.last(),
            statusLines = MAX_STATUS_LINES,
            statusInline = false,
            date = content.dateShort,
            dateInline = true,
            showBar = false,
            showButton = false,
            actionWithheld = content.action != null,
            complete = false,
        )
    }

    private fun place(content: WaterWidgetContent, widthDp: Float, heightDp: Float, m: TextMetrics, button: Boolean): WaterFit? {
        for (style in STYLES) {
            for (layout in WaterLayout.values()) {
                val fit = when (layout) {
                    WaterLayout.WIDE -> wide(content, style, widthDp, heightDp, m, button)
                    WaterLayout.NARROW -> narrow(content, style, widthDp, heightDp, m, button)
                }
                if (fit != null) return fit
            }
        }
        return null
    }

    private fun dates(content: WaterWidgetContent): List<String?> =
        listOfNotNull(content.date, content.dateShort).distinct().ifEmpty { listOf(null) }

    private fun labelWidth(m: TextMetrics, style: WaterStyle) =
        m.width(QuickHydrationPresenter.LABEL, style.labelSp, true) * SLACK + (if (style.showMark) MARK_DP else 0f)

    /** A TextView of [lines] lines at [sp], with its font padding. */
    private fun height(m: TextMetrics, sp: Float, lines: Int) = m.lineHeight(sp) + (lines - 1) * m.lineStep(sp)

    private fun wide(c: WaterWidgetContent, style: WaterStyle, w: Float, h: Float, m: TextMetrics, button: Boolean): WaterFit? {
        val inner = w - 2 * style.paddingH
        val room = h - 2 * style.paddingV
        val info = inner - if (button) buttonWidth(m, style.buttonSp) + BUTTON_GAP_DP else 0f
        if (info < MIN_INFO_DP || (button && room < BUTTON_MIN_DP)) return null
        val label = labelWidth(m, style)
        if (label > info) return null
        val statuses = fewestLinesFirst(c.status) { lines(m, it, style.statusSp, false, info, MAX_STATUS_LINES) }
        for ((status, statusLines) in statuses) {
            for (date in dates(c)) {
                val dateWidth = date?.let { m.width(it, style.dateSp, false) * SLACK } ?: 0f
                val inline = date == null || label + GAP_DP + dateWidth <= info
                if (!inline && dateWidth > info) continue
                val bar = style.showBar && c.value != null
                var used = m.lineHeight(style.labelSp) + ROW_GAP_DP + height(m, style.statusSp, statusLines)
                if (!inline) used += ROW_GAP_DP + m.lineHeight(style.dateSp)
                if (bar) used += BAR_DP
                if (used > room) continue
                return WaterFit(
                    WaterLayout.WIDE, style, status, statusLines, statusInline = false, date = date, dateInline = inline,
                    showBar = bar, showButton = button, actionWithheld = false, complete = true,
                )
            }
        }
        return null
    }

    private fun narrow(c: WaterWidgetContent, style: WaterStyle, w: Float, h: Float, m: TextMetrics, button: Boolean): WaterFit? {
        val inner = w - 2 * style.paddingH
        val room = h - 2 * style.paddingV
        if (inner < MIN_INFO_DP || (button && room < BUTTON_MIN_DP)) return null
        val label = labelWidth(m, style)
        if (label > inner) return null
        val buttonRoom = if (button) buttonWidth(m, style.buttonSp) else 0f
        // The bottom row always lays out the bar (invisible when not drawn)
        // with its start margin, so that margin is taken whether or not the
        // bar shows (13E3 review, F4: "+1" was squeezed by 8 dp beside the
        // full date at 2 × 1).
        val rowFixed = GAP_DP + if (button) BUTTON_GAP_DP + buttonRoom else 0f
        if (rowFixed > inner) return null
        fun inline(status: String) = label + GAP_DP + m.width(status, style.statusSp, false) * SLACK <= inner
        val statuses = fewestLinesFirst(c.status) {
            if (inline(it)) 1 else lines(m, it, style.statusSp, false, inner, MAX_STATUS_LINES)
        }
        for ((status, statusLines) in statuses) {
            val statusInline = inline(status)
            for (date in dates(c)) {
                val dateWidth = date?.let { m.width(it, style.dateSp, false) * SLACK } ?: 0f
                // The bottom row: the date, then the bar (if it has room), then the button.
                val dateInline = date == null || dateWidth + rowFixed <= inner
                if (!dateInline && dateWidth > inner) continue
                var used = m.lineHeight(style.labelSp)
                if (!statusInline) used += ROW_GAP_DP + height(m, style.statusSp, statusLines)
                if (!dateInline) used += ROW_GAP_DP + m.lineHeight(style.dateSp)
                val bottomText = if (dateInline && date != null) m.lineHeight(style.dateSp) else 0f
                val bottom = max(bottomText, if (button) BUTTON_MIN_DP else 0f)
                if (bottom > 0f) used += ROW_GAP_DP + bottom
                if (used > room) continue
                val free = inner - (if (dateInline) dateWidth else 0f) - rowFixed - (if (button) 0f else GAP_DP)
                val bar = style.showBar && c.value != null && free >= MIN_BAR_DP
                return WaterFit(
                    WaterLayout.NARROW, style, status, statusLines, statusInline, date, dateInline,
                    showBar = bar, showButton = button, actionWithheld = false, complete = true,
                )
            }
        }
        return null
    }

    /**
     * The wordings that fit, with their line counts: fewer lines first, and
     * the fuller wording first among equals. A longer wording is used only
     * where it takes no more lines than a shorter one (13E3 review, F4:
     * "1 / 3 · Minimum Day" on two lines rather than "1 / 3 glasses ·
     * Minimum Day" on three).
     */
    private inline fun fewestLinesFirst(statuses: List<String>, lines: (String) -> Int?): List<Pair<String, Int>> =
        statuses.mapNotNull { s -> lines(s)?.let { s to it } }.sortedBy { it.second }

    /** The lines [text] takes wrapped at spaces in [width] dp; null if a word alone is wider or it needs more than [maxLines]. */
    private fun lines(m: TextMetrics, text: String, sp: Float, bold: Boolean, width: Float, maxLines: Int): Int? {
        fun fits(s: String) = m.width(s, sp, bold) * SLACK <= width
        var count = 1
        var line = ""
        for (word in text.split(' ').filter { it.isNotEmpty() }) {
            if (!fits(word)) return null
            val joined = if (line.isEmpty()) word else "$line $word"
            if (fits(joined)) {
                line = joined
            } else {
                count++
                line = word
            }
        }
        return count.takeIf { it <= maxLines }
    }
}
