package com.nextrep.nextrep.widget

import java.time.LocalDate
import kotlin.math.max

/** What the NextRep Water widget shows (ANDROID_WIDGET_SPEC § 6). */
internal enum class WaterWidgetState {
    /** Today's Water, below its target: the count. */
    ACTIVE,

    /** Today is a Minimum Day: the effective target is the minimum. */
    MINIMUM_DAY,

    /** At or above the effective target. */
    GOAL_REACHED,

    /** Today's entry of a snapshot generated on another date (13E1, condition B). */
    DISPLAY_ONLY,

    /** A marker left by a development build of the interactive widget: no count (O6, M7). */
    UNCERTAIN,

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

    /** No snapshot, one that isn't the contract, or one the interactive build withdrew (H9). */
    UNAVAILABLE,
}

/**
 * One render of the NextRep Water widget, before fitting it to a size.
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
    /** "Open Water" is offered: today's count is shown, so today's Water card exists in NextRep. */
    val openWater: Boolean = false,
) {
    /** One spoken summary of the widget (the area that opens NextRep). */
    val description: String
        get() = listOfNotNull(QuickHydrationPresenter.SPOKEN_NAME, spokenDate, spokenStatus)
            .joinToString(". ", postfix = ".") { it.removeSuffix(".") }
}

/**
 * Picks what the NextRep Water widget shows from the snapshot and the
 * marker. Kotlin computes no progress: the value, the effective target,
 * Minimum Day and "reached" are Dart's, from storage.
 *
 * "Open Water" ([WaterWidgetContent.openWater]) is offered only beside
 * today's count, reached or not: an active Arc, today a challenge date,
 * Water among today's habits, and no marker. It only opens NextRep, which
 * resolves everything again from storage. A snapshot's `renderToken`
 * (interactive builds wrote one) is never read.
 */
internal object QuickHydrationPresenter {
    const val LABEL = "Water"
    const val BUTTON = "Open Water"
    const val SPOKEN_BUTTON = "Open Water in NextRep"
    const val SPOKEN_NAME = "NextRep Water"

    const val WATER_OFF = "Water isn't in today's habits"
    const val UNCERTAIN = "Open NextRep to check today's Water"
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

    fun present(read: SnapshotRead, marker: MarkerState, today: LocalDate): WaterWidgetContent {
        val snapshot = (read as? SnapshotRead.Valid)?.snapshot?.takeUnless { it.needsUpdate }
            ?: return message(WaterWidgetState.UNAVAILABLE, OPEN, null)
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
        return counted(snapshot, day, water, today)
    }

    private fun counted(
        snapshot: ArcSnapshot,
        day: ArcSnapshot.Day,
        water: ArcSnapshot.Water,
        today: LocalDate,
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
        val state = when {
            reached -> WaterWidgetState.GOAL_REACHED
            snapshot.generatedOn != today -> WaterWidgetState.DISPLAY_ONLY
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
            openWater = snapshot.home == ArcSnapshot.Home.ACTIVE,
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
    /** "Water" is written; without it the mark stands for it ([WaterWidgetSizing.SMALLEST_MARK] only). */
    val showLabel: Boolean = true,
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
    /** "Open Water" is drawn (the content offers it, and it fits with every essential). */
    val showButton: Boolean,
    /**
     * The content offers "Open Water" but this size can't draw it with the
     * count, the date and the label at the user's text scale: no button,
     * and the whole widget opens NextRep. Never a shrunken button.
     */
    val actionWithheld: Boolean,
    /** Every essential (label, status, date) is shown in full. False only in the last resort. */
    val complete: Boolean,
    /** One row only: the date ends [status] ("3 / 8 · 8 Dec") and has no place of its own. */
    val dateInStatus: Boolean = false,
)

/**
 * Measured fitting for the two NextRep Water layouts.
 *
 * At larger text the decoration goes first (the bar, then the mark), then
 * the style tightens, then the wording shortens; the label, the count or
 * the state's words, and the date are kept. The button is never shrunk
 * below 48 × 48 dp and is never drawn without the essentials beside it:
 * where it can't be, it is withheld (the whole widget still opens NextRep)
 * rather than squeezed.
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

    /** Tried without the button, only when no other style shows every essential. */
    val SMALLEST = WaterStyle(12f, 12f, 12f, 12f, 8f, 4f, showMark = false, showBar = false)
    val SMALLEST_MARK = SMALLEST.copy(showMark = true, showLabel = false)

    fun buttonWidth(m: TextMetrics, sp: Float): Float =
        max(BUTTON_MIN_DP, m.width(QuickHydrationPresenter.BUTTON, sp, true) * SLACK + 2 * BUTTON_PADDING_H_DP)

    fun fit(content: WaterWidgetContent, widthDp: Float, heightDp: Float, m: TextMetrics): WaterFit {
        if (content.openWater) {
            place(content, widthDp, heightDp, m, button = true)?.let { return it }
        }
        val withheld = place(content, widthDp, heightDp, m, button = false) ?: smallest(content, widthDp, heightDp, m)
        withheld?.let { return it.copy(actionWithheld = content.openWater) }
        // Last resort: the most compact style, the shortest wording, the
        // status ellipsized, never blank. A date only if it fits whole.
        val style = SMALLEST
        val beside = widthDp - 2 * style.paddingH - labelWidth(m, style) - GAP_DP
        return WaterFit(
            layout = WaterLayout.WIDE,
            style = style,
            status = content.status.last(),
            statusLines = MAX_STATUS_LINES,
            statusInline = false,
            date = content.dateShort?.takeIf { m.width(it, style.dateSp, false) * SLACK <= beside },
            dateInline = true,
            showBar = false,
            showButton = false,
            actionWithheld = content.openWater,
            complete = false,
        )
    }

    /**
     * No ordinary style fits (2 × 1 at the largest text): 12 sp throughout,
     * then the count without its extra words, then the mark in place of
     * "Water". The count and the whole date stay (13I-B: "29 Dec" wrapped
     * and read "29"). TalkBack still reads everything.
     */
    private fun smallest(content: WaterWidgetContent, widthDp: Float, heightDp: Float, m: TextMetrics): WaterFit? {
        fun at(c: WaterWidgetContent, style: WaterStyle) = place(c, widthDp, heightDp, m, button = false, styles = listOf(style))
        at(content, SMALLEST)?.let { return it }
        if (content.value == null || content.target == null) return null
        val count = content.copy(status = listOf("${content.value}\u00A0/\u00A0${content.target}"))
        return at(count, SMALLEST) ?: at(count, SMALLEST_MARK) ?: oneRow(count, widthDp, heightDp, m)
    }

    /** Too low for two rows (a landscape 2 × 1 at the largest text): "Water", the count and the date on one. */
    private fun oneRow(c: WaterWidgetContent, widthDp: Float, heightDp: Float, m: TextMetrics): WaterFit? {
        val style = SMALLEST
        val date = c.dateShort ?: return null
        val status = "${c.status.single()} · ${date.replace(' ', '\u00A0')}"
        val used = labelWidth(m, style) + GAP_DP + m.width(status, style.statusSp, false) * SLACK
        if (used > widthDp - 2 * style.paddingH || m.lineHeight(style.labelSp) > heightDp - 2 * style.paddingV) return null
        return WaterFit(
            WaterLayout.NARROW, style, status, statusLines = 1, statusInline = true, date = date, dateInline = true,
            showBar = false, showButton = false, actionWithheld = false, complete = true, dateInStatus = true,
        )
    }

    private fun place(
        content: WaterWidgetContent,
        widthDp: Float,
        heightDp: Float,
        m: TextMetrics,
        button: Boolean,
        styles: List<WaterStyle> = STYLES,
    ): WaterFit? {
        for (style in styles) {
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
        (if (style.showLabel) m.width(QuickHydrationPresenter.LABEL, style.labelSp, true) * SLACK else 0f) +
            (if (style.showMark) MARK_DP else 0f)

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
        // bar shows (13E3 review, F4: the button was squeezed by 8 dp beside the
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
