package com.nextrep.nextrep.widget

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
 * Which rows a render includes, fitted to the size and the current text
 * scale. The system text scale is never reduced: rows are hidden instead,
 * never drawn clipped. Heights and widths are estimated from the text
 * sizes, conservatively.
 *
 * In priority order:
 *
 * 1. The date (its own row when narrow, the title's row when wide, the
 *    header when large; up to three lines, or its short form "Updated
 *    1 Dec" when the full "Last updated Tue 1 Dec" would crowd out the
 *    title): every render is visibly dated (ANDROID_WIDGET_SPEC § 4.4),
 *    always.
 * 2. The title's first line (the day line or the state's message). Only
 *    when it and the date can't both fit (a 2 × 1 at 200 % text, a stale
 *    date) is the title left out rather than drawn clipped.
 * 3. The title's further lines (up to three in all), if it needs them.
 * 4. The detail (today's habits or the state's guidance).
 * 5. Then, only if 2–4 are shown where needed and while they fit, the
 *    badge line (Minimum Day, Perfect Day, a scheduled pause; two lines
 *    if it needs them), the Arc row (bar and "20% of Arc") and the habits
 *    bar; once one is dropped, so is every row after it.
 *
 * Only very large text in the smallest sizes leaves out the title, its
 * second line or the detail (a 2 × 1 at 200 %): the spoken summary still
 * says them ([ArcWidgetPresenter.spoken]).
 */
internal data class ArcFit(
    val layout: ArcLayout,
    /** False only when the title and the date can't both fit: the date wins. */
    val showTitle: Boolean,
    val titleLines: Int,
    val showDetail: Boolean,
    /** The detail's short form ("4/6 today"): always when narrow, else when the long one would be cut. */
    val shortDetail: Boolean,
    val showDate: Boolean,
    /** The date's short form ([ArcWidgetContent.dateShort]) where the full one doesn't fit well. */
    val shortDate: Boolean,
    /** 1–3: a long date ("Last updated Tue 1 Dec") may wrap when narrow or large. */
    val dateLines: Int,
    /** The "NextRep" word beside the mark in the large layout's header (the date there always shows). */
    val showWordmark: Boolean,
    val showArcRow: Boolean,
    val showArcBar: Boolean,
    val showHabitsBar: Boolean,
    val showBadge: Boolean,
    /** 1 or 2, like [dateLines]. */
    val badgeLines: Int,
)

internal object ArcWidgetSizing {
    /**
     * Widths at or above this are wide; heights at or above [TALL_DP]
     * large. One row is up to about 110 dp tall (a Pixel 2 × 1 or 4 × 1
     * reports about 100–105 dp), two rows from about 110 dp on dense grids
     * to about 220 dp on Pixel: one row is never large, so it keeps the
     * Arc bar beside the title row instead of a header.
     */
    const val WIDE_DP = 180
    const val TALL_DP = 120

    // Text sizes in sp, as in the layouts (res/layout/arc_widget_*.xml).
    const val TITLE_SP_NARROW = 14f
    const val TITLE_SP_WIDE = 15f
    const val TITLE_SP_LARGE = 19f
    const val DETAIL_SP = 13f
    const val SMALL_SP = 12f

    private const val PADDING_DP = 24f // 12 dp top and bottom
    private const val HORIZONTAL_PADDING_DP = 28f // 14 dp each side
    private const val LINE = 1.25f // line height per text size
    private const val CHAR_WIDTH = 0.56f // average glyph width per text size (bold, conservative)
    private const val REGULAR_CHAR_WIDTH = 0.5f // the same for regular weight (measured ≈ 0.46–0.5)
    private const val BAR_DP = 10f // 6 dp bar + 4 dp gap
    private const val GAP_DP = 3f
    private const val MARK_DP = 18f

    fun bucket(widthDp: Int, heightDp: Int): ArcLayout = when {
        heightDp >= TALL_DP -> ArcLayout.LARGE
        widthDp >= WIDE_DP -> ArcLayout.WIDE
        else -> ArcLayout.NARROW
    }

    fun fit(content: ArcWidgetContent, widthDp: Int, heightDp: Int, fontScale: Float): ArcFit {
        val layout = bucket(widthDp, heightDp)
        val scale = fontScale.coerceAtLeast(0.5f)
        fun line(sp: Float) = sp * scale * LINE
        fun textWidth(text: String?, sp: Float) = (text?.length ?: 0) * sp * scale * CHAR_WIDTH
        val titleSp = when (layout) {
            ArcLayout.NARROW -> TITLE_SP_NARROW
            ArcLayout.WIDE -> TITLE_SP_WIDE
            ArcLayout.LARGE -> TITLE_SP_LARGE
        }
        fun regularWidth(text: String?, sp: Float) = (text?.length ?: 0) * sp * scale * REGULAR_CHAR_WIDTH

        /** Lines [text] takes when wrapped at word breaks in [room] dp (estimated; [bold] for titles). */
        fun wrappedLines(text: String?, sp: Float, room: Float, bold: Boolean = false): Int {
            if (text.isNullOrEmpty()) return 1
            fun width(s: String) = if (bold) textWidth(s, sp) else regularWidth(s, sp)
            var lines = 1
            var width = 0f
            for (word in text.split(' ')) {
                val w = width(word)
                val next = if (width == 0f) w else width + width(" ") + w
                if (next <= room || width == 0f) {
                    width = next
                } else {
                    lines++
                    width = w
                }
            }
            return lines
        }
        val inner = widthDp - HORIZONTAL_PADDING_DP
        val height = heightDp.toFloat()
        val hasDate = content.dateLabel != null
        val shortDetail = layout == ArcLayout.NARROW || regularWidth(content.detail, DETAIL_SP) > inner

        // 1. The date, always: the full label, or its short form
        // ("Updated 1 Dec") where the full one would crowd out the title or
        // not fit at all.
        class DateFit(val text: String?) {
            val wordmark = layout == ArcLayout.LARGE &&
                textWidth(ArcWidgetPresenter.BRAND, SMALL_SP) + regularWidth(text, SMALL_SP) + MARK_DP + 16f <= inner
            val room = when (layout) {
                ArcLayout.NARROW -> inner
                ArcLayout.WIDE -> Float.MAX_VALUE // on the title's row, beside it
                ArcLayout.LARGE -> inner - MARK_DP - 8f - if (wordmark) textWidth(ArcWidgetPresenter.BRAND, SMALL_SP) + 8f else 0f
            }
            val lines = if (layout == ArcLayout.WIDE) 1 else wrappedLines(text, SMALL_SP, room).coerceAtMost(3)
            val extent = when (layout) {
                ArcLayout.NARROW -> if (text != null) GAP_DP + line(SMALL_SP) * lines else 0f
                ArcLayout.WIDE -> 0f
                ArcLayout.LARGE -> maxOf(line(SMALL_SP) * lines, MARK_DP) + GAP_DP
            }
            val leavesTitle get() = PADDING_DP + extent + line(titleSp) <= heightDp
            val fits get() = PADDING_DP + extent <= heightDp
        }
        val full = DateFit(content.dateLabel)
        val date = if (
            content.dateShort != content.dateLabel && !full.leavesTitle &&
            DateFit(content.dateShort).let { it.leavesTitle || (it.fits && !full.fits) }
        ) {
            DateFit(content.dateShort)
        } else {
            full
        }
        val shortDate = date !== full
        val showWordmark = date.wordmark
        val dateLines = date.lines
        val titleRoom = when (layout) {
            ArcLayout.WIDE -> inner - MARK_DP - if (hasDate) regularWidth(date.text, SMALL_SP) + 8f else 0f
            else -> inner
        }.coerceAtLeast(40f)
        var used = PADDING_DP + date.extent

        // 2. The title's first line.
        val showTitle = !hasDate || used + line(titleSp) <= height
        if (showTitle) used += line(titleSp)

        // 3. The title's further lines.
        val titleWants = wrappedLines(content.title, titleSp, titleRoom, bold = true).coerceAtMost(3)
        var titleLines = 1
        while (showTitle && titleLines < titleWants && used + line(titleSp) <= height) {
            titleLines++
            used += line(titleSp)
        }

        // 4. The detail.
        val detailHeight = GAP_DP + line(DETAIL_SP)
        val showDetail = showTitle && content.detail != null && used + detailHeight <= height
        if (showDetail) used += detailHeight

        // 5. Optional rows in priority order; once one doesn't fit, none
        // after it is shown (a later, smaller row never jumps a dropped
        // one), and none at all once a title line or the detail is cut.
        var room = showTitle && titleLines == titleWants && showDetail == (content.detail != null)
        fun take(extra: Float): Boolean {
            room = room && used + extra <= height
            if (room) used += extra
            return room
        }
        // The badge carries meaning (Minimum Day, Perfect Day, a scheduled
        // pause), so it comes before any decoration.
        val badgeLines = wrappedLines(content.badge, SMALL_SP, inner).coerceAtMost(2)
        val showBadge = content.badge != null && take(GAP_DP + line(SMALL_SP) * badgeLines)
        val arcRowHeight = if (layout == ArcLayout.NARROW) BAR_DP else GAP_DP + maxOf(line(SMALL_SP), BAR_DP)
        val showArcBar = content.arcPercent != null && take(arcRowHeight)
        val showArcRow = showArcBar && layout != ArcLayout.NARROW
        val hasHabits = content.habitsDone != null && (content.habitsTotal ?: 0) > 0
        val showHabitsBar = hasHabits && layout == ArcLayout.LARGE && take(BAR_DP)
        return ArcFit(
            layout = layout,
            showTitle = showTitle,
            titleLines = titleLines,
            showDetail = showDetail,
            shortDetail = shortDetail,
            showDate = hasDate,
            shortDate = shortDate,
            dateLines = dateLines,
            showWordmark = showWordmark,
            showArcRow = showArcRow,
            showArcBar = showArcBar,
            showHabitsBar = showHabitsBar,
            showBadge = showBadge,
            badgeLines = badgeLines,
        )
    }
}
