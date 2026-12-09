package com.nextrep.nextrep.widget

import kotlin.math.max
import kotlin.math.min

/** The size buckets of ANDROID_WIDGET_SPEC § 4.2. */
internal enum class ArcLayout {
    /** About 2 × 1. */
    NARROW,

    /** About 3–5 × 1. */
    WIDE,

    /** At least 3 × 2 (and a tall 2 × 2). */
    LARGE,
}

/**
 * How text measures where the widget is drawn. In the app it is the
 * device's own font at the current text scale ([AndroidTextMetrics]); the
 * JVM tests use Roboto's advance widths at a given linear scale. Every
 * size is in dp, with the user's text scale already applied: nothing here
 * ever reduces it.
 */
internal interface TextMetrics {
    /** The width of [text] on one line at [sp]. */
    fun width(text: String, sp: Float, bold: Boolean): Float

    /** The height of a one-line TextView at [sp], font padding included (as the layouts draw it). */
    fun lineHeight(sp: Float): Float

    /** What each further line of the same TextView adds. */
    fun lineStep(sp: Float): Float
}

/** How a render words one row, from its full form to its most compact. */
internal enum class Wording { FULL, MID, SHORT }

/**
 * One way of drawing the widget: type sizes, padding, the mark, and the
 * wording of each row. [ArcWidgetSizing.styles] lists them from the
 * roomiest to the most compact.
 */
internal data class ArcStyle(
    val titleSp: Float,
    val detailSp: Float,
    /**
     * The compact layout (res/layout/arc_widget_compact.xml): the rows
     * stacked with no mark, no font padding and no gaps, and padding
     * 10 × 4 dp instead of 14 × 12 dp.
     */
    val compact: Boolean,
    val title: Wording,
    val detail: Wording,
    val date: Wording,
    /**
     * The final compact fallback ([ArcWidgetSizing.TIGHT]): the compact
     * layout with its side padding cut to 6 dp, essentials only.
     */
    val tight: Boolean = false,
)

/**
 * What a render shows, fitted to its size and the device's text scale.
 * Rows are hidden, never drawn clipped: every shown row has room for all
 * its lines ([titleLines] and so on), so no TextView needs to ellipsize.
 */
internal data class ArcFit(
    val layout: ArcLayout,
    val style: ArcStyle,
    /**
     * Every essential row is shown in full: the date, the title (the Arc
     * day, or the state's message) and, where the state has them, today's
     * counts or the message that replaces them. False only where a size
     * can't hold them even in the most compact style (docs/PHASE_13E2.md,
     * independent-review corrections, F1).
     */
    val complete: Boolean,
    val title: String,
    val showTitle: Boolean,
    val titleLines: Int,
    val detail: String?,
    val showDetail: Boolean,
    val detailLines: Int,
    val date: String?,
    val showDate: Boolean,
    /** 1–3. */
    val dateLines: Int,
    /**
     * The date is drawn at the end of the detail's one line ("4/6 habits ·
     * 8 Dec"), not on a row of its own: the final compact fallback, where
     * a short wide cell has two rows for three essentials.
     */
    val dateInline: Boolean = false,
    val showMark: Boolean,
    /** The "NextRep" word beside the mark in the large layout's header. */
    val showWordmark: Boolean,
    val showArcRow: Boolean,
    val showArcBar: Boolean,
    val showHabitsBar: Boolean,
    val showBadge: Boolean,
    /** 1–3. */
    val badgeLines: Int,
) {
    val compactPadding get() = style.compact
    val titleSp get() = style.titleSp
    val detailSp get() = style.detailSp
}

/**
 * Fits the Arc Progress widget to its size at the device's text scale
 * (ANDROID_WIDGET_SPEC § 4.2, A11), essential information first.
 *
 * Priority, highest first:
 *
 * 1. The date: never hidden while the content has one (every render is
 *    visibly dated).
 * 2. The title: the Arc day and its total ("Day 18 of 92"), or the
 *    state's message ("Open NextRep to update", "Paused after Day 12 of
 *    92").
 * 3. Today's habit counts ("4 of 6 habits today"), or the message that
 *    replaces them while they are uncertain.
 * 4. State indicators: guidance ("Resume in NextRep") and the badge
 *    (Minimum Day, Perfect Day, a scheduled pause).
 * 5. Decoration: the Arc bar with "20% of Arc", the habits bar and the
 *    "NextRep" wordmark.
 *
 * To keep 1–3 whole, decoration and space go first: the [styles] are
 * tried in order, roomiest first. Each gives up something before meaning:
 * padding and the mark; then shorter forms of the same words ("4 of 6
 * habits today" → "4/6 habits today" → "4/6 habits", "Tue 8 Dec" → "8
 * Dec", "Day 18 of 92" → "Day 18/92"); then the title's type, a step at a
 * time, down to the 12 sp the date already uses. The user's text scale
 * applies to every size and is never reduced. The first style whose
 * essentials all fit is used, and 4–5 are added in order while they fit;
 * once one doesn't, nothing after it is shown.
 *
 * If no style fits (a size too small for the essentials at that text
 * scale), the final compact fallback ([TIGHT], 13E2 compact closure)
 * tries, at 12 sp with 6 dp side padding and no decoration: the content's
 * own wordings with the date beside the counts on one line where three
 * rows don't fit; then the state's short labels over the date
 * ([ArcWidgetContent.fallbacks]: "Paused", "Out of date", "Ended early"),
 * each label alone, the date alone. A form that gives up an essential is
 * marked incomplete. Never a blank card at any real size, never a bare
 * date while a label fits, nothing ever drawn clipped.
 */
internal object ArcWidgetSizing {
    /**
     * Widths at or above this are wide; heights at or above [TALL_DP]
     * large. One row is up to about 110 dp tall (a Pixel 2 × 1 or 4 × 1
     * reports about 95–105 dp), two rows from about 110 dp on dense grids
     * to about 220 dp on Pixel: one row is never large.
     */
    const val WIDE_DP = 180f
    const val TALL_DP = 120f

    // Base text sizes in sp, as in the layouts (res/layout/arc_widget_*.xml).
    const val TITLE_SP_NARROW = 14f
    const val TITLE_SP_WIDE = 15f
    const val TITLE_SP_LARGE = 19f
    const val DETAIL_SP = 13f
    const val SMALL_SP = 12f

    /** The title's type steps below a layout's base size; never below [SMALL_SP]. */
    val TITLE_STEPS = listOf(17f, 15f, 14f, 13f, 12f)

    const val PADDING_H_DP = 14f
    const val PADDING_V_DP = 12f
    const val COMPACT_PADDING_H_DP = 10f
    const val COMPACT_PADDING_V_DP = 4f

    /** The final compact fallback's side padding (its top and bottom stay [COMPACT_PADDING_V_DP]). */
    const val TIGHT_PADDING_H_DP = 6f

    /** Between the counts and the date when they share a line. */
    const val INLINE_SEPARATOR = " · "

    /** The final compact fallback's style: the compact layout at 12 sp. */
    val TIGHT = ArcStyle(SMALL_SP, SMALL_SP, compact = true, Wording.SHORT, Wording.SHORT, Wording.SHORT, tight = true)
    private const val GAP_DP = 3f // a row's top margin
    private const val BAR_DP = 10f // a 6 dp bar and its 4 dp margin
    private const val PROGRESS_DP = 6f
    private const val NARROW_MARK_DP = 18f // 14 dp and its 4 dp margin
    private const val WIDE_MARK_DP = 22f // 16 dp and its 6 dp margin
    private const val LARGE_MARK_DP = 18f
    private const val DATE_GAP_DP = 8f // the date's start margin beside the title or the mark
    private const val WORDMARK_GAP_DP = 6f
    private const val MIN_TITLE_ROOM_DP = 40f

    /** Measured text must fit with this much to spare (rounding, kerning). */
    private const val SLACK = 1.02f

    private const val MAX_TITLE_LINES = 3
    private const val MAX_DETAIL_LINES = 2
    private const val MAX_DATE_LINES = 3
    private const val MAX_BADGE_LINES = 2

    fun bucket(widthDp: Float, heightDp: Float): ArcLayout = when {
        heightDp >= TALL_DP -> ArcLayout.LARGE
        widthDp >= WIDE_DP -> ArcLayout.WIDE
        else -> ArcLayout.NARROW
    }

    fun baseTitleSp(layout: ArcLayout) = when (layout) {
        ArcLayout.NARROW -> TITLE_SP_NARROW
        ArcLayout.WIDE -> TITLE_SP_WIDE
        ArcLayout.LARGE -> TITLE_SP_LARGE
    }

    /** The styles a layout tries, roomiest first (see the object's comment). */
    fun styles(layout: ArcLayout): List<ArcStyle> {
        val base = baseTitleSp(layout)
        val full = Wording.FULL
        val short = Wording.SHORT
        return buildList {
            add(ArcStyle(base, DETAIL_SP, compact = false, full, full, full))
            add(ArcStyle(base, DETAIL_SP, compact = true, full, full, full))
            add(ArcStyle(base, DETAIL_SP, compact = true, full, Wording.MID, full))
            add(ArcStyle(base, DETAIL_SP, compact = true, full, short, full))
            add(ArcStyle(base, DETAIL_SP, compact = true, full, short, short))
            add(ArcStyle(base, DETAIL_SP, compact = true, short, short, short))
            for (sp in TITLE_STEPS) {
                if (sp < base) add(ArcStyle(sp, min(DETAIL_SP, sp), compact = true, short, short, short))
            }
        }
    }

    fun fit(content: ArcWidgetContent, widthDp: Float, heightDp: Float, metrics: TextMetrics): ArcFit {
        val layout = bucket(widthDp, heightDp)
        val styles = styles(layout)
        for (style in styles) {
            var best = Placement(content, layout, style, widthDp, heightDp, metrics).complete() ?: continue
            // A style is reached by shortening every wording before the type
            // steps down; where the room was height, not width, give each
            // row its full wording back if it still fits (date, title, then
            // detail).
            for (fuller in listOf(
                { s: ArcStyle -> s.copy(date = Wording.FULL) },
                { s: ArcStyle -> s.copy(title = Wording.FULL) },
                { s: ArcStyle -> s.copy(detail = Wording.MID) },
                { s: ArcStyle -> s.copy(detail = Wording.FULL) },
            )) {
                val candidate = fuller(best.style)
                if (candidate == best.style) continue
                Placement(content, layout, candidate, widthDp, heightDp, metrics).complete()?.let { best = it }
            }
            return best
        }
        return tight(content, layout, widthDp, heightDp, metrics)
    }

    /** One form the final compact fallback tries: a bold title row, the essential detail, the date. */
    private data class Form(val title: String?, val detail: String?, val date: String?, val essentials: Boolean)

    /**
     * The final compact fallback: the content's own wordings (fullest
     * first, the date kept full longest, then the title, then the
     * detail), each stacked and then with the date beside the detail;
     * then the state's [ArcWidgetContent.fallbacks]. The first form whose
     * every row fits whole is drawn; nothing optional is added.
     */
    private fun tight(content: ArcWidgetContent, layout: ArcLayout, widthDp: Float, heightDp: Float, m: TextMetrics): ArcFit {
        val inner = widthDp - 2 * TIGHT_PADDING_H_DP
        val room = heightDp - 2 * COMPACT_PADDING_V_DP
        val sp = SMALL_SP
        val details = if (content.detailEssential) listOf(content.detail, content.detailMid, content.detailShort) else listOf(null)
        val own = buildList {
            for (date in listOf(content.dateLabel, content.dateShort).distinct()) {
                for (title in listOf(content.title, content.titleCompact).distinct()) {
                    for (detail in details.distinct()) add(Form(title, detail, date, essentials = true))
                }
            }
        }
        val forms = own + content.fallbacks.map { Form(it.title, null, it.date, it.keepsEssentials) }
        for (form in forms) {
            for (inline in listOf(false, true)) {
                if (inline && (form.detail == null || form.date == null)) continue
                val titleLines = form.title?.let { lines(m, it, sp, true, inner, MAX_TITLE_LINES) ?: continue } ?: 0
                val detailLines = form.detail?.let {
                    if (inline) {
                        1.takeIf { fitsLine(m, form.detail + INLINE_SEPARATOR + form.date, sp, false, inner) } ?: continue
                    } else {
                        lines(m, it, sp, false, inner, MAX_DETAIL_LINES) ?: continue
                    }
                } ?: 0
                val dateLines = if (inline || form.date == null) 0 else lines(m, form.date, sp, false, inner, MAX_DATE_LINES) ?: continue
                if ((titleLines + detailLines + dateLines) * m.lineStep(sp) > room) continue
                return tightFit(content, layout, form, inline, titleLines, detailLines, dateLines)
            }
        }
        // Smaller than one row of text: below every size a launcher gives.
        return tightFit(content, layout, Form(null, null, null, essentials = false), false, 0, 0, 0)
    }

    private fun tightFit(
        content: ArcWidgetContent,
        layout: ArcLayout,
        form: Form,
        inline: Boolean,
        titleLines: Int,
        detailLines: Int,
        dateLines: Int,
    ) = ArcFit(
        layout = layout,
        style = TIGHT,
        complete = form.essentials,
        title = form.title ?: content.title,
        showTitle = form.title != null,
        titleLines = titleLines.coerceAtLeast(1),
        detail = form.detail,
        showDetail = form.detail != null,
        detailLines = detailLines.coerceAtLeast(1),
        date = form.date,
        showDate = form.date != null,
        dateLines = dateLines.coerceAtLeast(1),
        dateInline = inline,
        showMark = false,
        showWordmark = false,
        showArcRow = false,
        showArcBar = false,
        showHabitsBar = false,
        showBadge = false,
        badgeLines = 1,
    )

    private fun fitsLine(m: TextMetrics, text: String, sp: Float, bold: Boolean, width: Float) =
        m.width(text, sp, bold) * SLACK <= width

    /**
     * The lines [text] takes wrapped at spaces in [width] dp, as a
     * TextView wraps it; null if one word alone is wider, or it needs
     * more than [maxLines].
     */
    private fun lines(m: TextMetrics, text: String, sp: Float, bold: Boolean, width: Float, maxLines: Int): Int? {
        var count = 1
        var line = ""
        for (word in text.split(' ').filter { it.isNotEmpty() }) {
            if (!fitsLine(m, word, sp, bold, width)) return null
            val joined = if (line.isEmpty()) word else "$line $word"
            if (fitsLine(m, joined, sp, bold, width)) {
                line = joined
            } else {
                count++
                line = word
            }
        }
        return count.takeIf { it <= maxLines }
    }

    /** One style tried at one size. */
    private class Placement(
        val content: ArcWidgetContent,
        val layout: ArcLayout,
        val style: ArcStyle,
        widthDp: Float,
        heightDp: Float,
        val m: TextMetrics,
    ) {
        val inner = widthDp - 2 * (if (style.compact) COMPACT_PADDING_H_DP else PADDING_H_DP)
        val room = heightDp - 2 * (if (style.compact) COMPACT_PADDING_V_DP else PADDING_V_DP)

        /** The compact layout: rows stacked, no mark, no font padding, no gaps. */
        val stack = style.compact
        val mark = !stack
        val gap = if (stack) 0f else GAP_DP
        val large = layout == ArcLayout.LARGE
        val maxTitleLines = if (large) MAX_TITLE_LINES + 1 else MAX_TITLE_LINES
        val maxDetailLines = if (large) MAX_DETAIL_LINES + 1 else MAX_DETAIL_LINES
        val maxBadgeLines = if (large) MAX_BADGE_LINES + 1 else MAX_BADGE_LINES

        val title = if (style.title == Wording.FULL) content.title else content.titleCompact
        val detail = when (style.detail) {
            Wording.FULL -> content.detail
            Wording.MID -> content.detailMid
            Wording.SHORT -> content.detailShort
        }
        val date = if (style.date == Wording.FULL) content.dateLabel else content.dateShort

        /** A TextView of [lines] lines at [sp]: with font padding, or without it in the compact layout. */
        fun height(lines: Int, sp: Float) =
            if (stack) lines * m.lineStep(sp) else m.lineHeight(sp) + (lines - 1) * m.lineStep(sp)

        fun lines(text: String, sp: Float, bold: Boolean, width: Float, maxLines: Int): Int? =
            lines(m, text, sp, bold, width, maxLines)

        // Where the date goes: its own row (narrow, compact), beside the
        // title on one line (wide), or in the header beside the mark (large).
        val dateBeside = layout == ArcLayout.WIDE && !stack
        val dateInHeader = large && !stack
        val dateWidth = date?.let { m.width(it, SMALL_SP, false) * SLACK } ?: 0f
        val headerDateRoom = inner - (if (mark) LARGE_MARK_DP + DATE_GAP_DP else 0f)
        val titleRoom = when {
            stack -> inner
            layout == ArcLayout.NARROW -> inner - NARROW_MARK_DP
            dateBeside -> inner - WIDE_MARK_DP - (if (date != null) dateWidth + DATE_GAP_DP else 0f)
            else -> inner
        }

        val dateLines: Int? = when {
            date == null -> 0
            dateBeside -> 1
            dateInHeader -> lines(date, SMALL_SP, false, headerDateRoom, MAX_DATE_LINES)
            else -> lines(date, SMALL_SP, false, inner, MAX_DATE_LINES)
        }
        val titleLines: Int? =
            if (titleRoom < MIN_TITLE_ROOM_DP) null else lines(title, style.titleSp, true, titleRoom, maxTitleLines)
        val detailLines: Int? = detail?.let { lines(it, style.detailSp, false, inner, maxDetailLines) }

        /** The title's block: its row (with the mark, and the date when wide), or below the header (large). */
        fun titleBlock(lines: Int) = when {
            stack -> height(lines, style.titleSp)
            layout == ArcLayout.NARROW -> max(height(lines, style.titleSp), 14f)
            dateBeside -> maxOf(height(lines, style.titleSp), if (date != null) height(1, SMALL_SP) else 0f, 16f)
            else -> GAP_DP + height(lines, style.titleSp)
        }

        /** The date's own row (narrow, compact) or the header (large); none when it is beside the title. */
        fun dateBlock(lines: Int) = when {
            dateBeside -> 0f
            dateInHeader -> max(18f, if (date == null) 0f else height(lines, SMALL_SP))
            date == null -> 0f
            else -> gap + height(lines, SMALL_SP)
        }

        fun detailBlock(lines: Int) = gap + height(lines, style.detailSp)

        val essentialDetail = content.detailEssential && detail != null

        /** Every essential whole, then the optional rows that fit; null if the essentials don't fit. */
        fun complete(): ArcFit? {
            val dLines = dateLines ?: return null
            val tLines = titleLines ?: return null
            var used = dateBlock(dLines) + titleBlock(tLines)
            if (essentialDetail) used += detailBlock(detailLines ?: return null)
            if (used > room) return null
            return withOptionals(used, dLines, tLines)
        }

        private fun withOptionals(start: Float, dLines: Int, tLines: Int): ArcFit {
            var used = start
            var open = true
            fun take(extra: Float?): Boolean {
                open = open && extra != null && used + extra <= room
                if (open) used += extra!!
                return open
            }
            // 4. State indicators: guidance, then the badge.
            val hint = !essentialDetail && detail != null && take(detailLines?.let(::detailBlock))
            val badgeLines = content.badge?.let { lines(it, SMALL_SP, false, inner, maxBadgeLines) }
            val showBadge = content.badge != null && take(badgeLines?.let { gap + height(it, SMALL_SP) })
            // 5. Decoration. The compact and narrow layouts draw the Arc bar
            // alone, the others with "20% of Arc" beside it.
            val barAlone = stack || layout == ArcLayout.NARROW
            val arcRow = if (barAlone) BAR_DP else GAP_DP + max(height(1, SMALL_SP), PROGRESS_DP)
            val showArcBar = content.arcPercent != null && take(arcRow)
            val hasHabits = content.habitsDone != null && (content.habitsTotal ?: 0) > 0
            val showHabitsBar = hasHabits && dateInHeader && take(BAR_DP)
            // The wordmark shares the header's row: it never pushes the date
            // onto another line, and when it is taller than the header
            // (no date, only the mark) the difference must fit too.
            val wordmark = dateInHeader && open && (
                date == null || lines(
                    date,
                    SMALL_SP,
                    false,
                    headerDateRoom - m.width(ArcWidgetPresenter.BRAND, SMALL_SP, true) * SLACK - WORDMARK_GAP_DP,
                    MAX_DATE_LINES,
                ) == dLines
                ) && take(max(0f, height(1, SMALL_SP) - dateBlock(dLines)))
            return ArcFit(
                layout = layout,
                style = style,
                complete = true,
                title = title,
                showTitle = true,
                titleLines = tLines,
                detail = detail,
                showDetail = essentialDetail || hint,
                detailLines = detailLines ?: 1,
                date = date,
                showDate = date != null,
                dateLines = dLines.coerceAtLeast(1),
                showMark = mark,
                showWordmark = wordmark,
                showArcRow = showArcBar && !barAlone,
                showArcBar = showArcBar,
                showHabitsBar = showHabitsBar,
                showBadge = showBadge,
                badgeLines = badgeLines ?: 1,
            )
        }
    }
}
