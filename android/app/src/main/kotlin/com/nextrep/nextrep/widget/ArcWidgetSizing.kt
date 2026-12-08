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
 * Which rows a render includes. The title, the detail (counts or the
 * state's guidance) and the date are always included. What doesn't fit
 * is dropped, meaning first kept: the badge line (Minimum Day, Perfect
 * Day, a scheduled pause) before the Arc row (bar and "20% of Arc"), then
 * the habits bar; once one is dropped, so is every row after it. The system text scale is never reduced: rows are
 * dropped instead. Heights are estimated from the text sizes and the
 * current font scale, conservatively.
 */
internal data class ArcFit(
    val layout: ArcLayout,
    val titleLines: Int,
    /** The "NextRep" word beside the mark in the large layout's header (the date there always shows). */
    val showWordmark: Boolean,
    val showArcRow: Boolean,
    val showArcBar: Boolean,
    val showHabitsBar: Boolean,
    val showBadge: Boolean,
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
        val inner = widthDp - HORIZONTAL_PADDING_DP
        // The wide layout puts the mark and the date on the title's row.
        val titleRoom = when (layout) {
            ArcLayout.WIDE -> inner - MARK_DP - textWidth(content.dateLabel, SMALL_SP) - 8f
            else -> inner
        }.coerceAtLeast(40f)
        val titleLines = if (textWidth(content.title, titleSp) <= titleRoom) 1 else 2
        // Essential rows: the title, the detail (when there is one) and the
        // date (its own row when narrow, the title's row when wide, the
        // header when large).
        var used = PADDING_DP + line(titleSp) * titleLines
        if (content.detail != null) used += GAP_DP + line(DETAIL_SP)
        when (layout) {
            ArcLayout.NARROW -> if (content.dateLabel != null) used += GAP_DP + line(SMALL_SP)
            ArcLayout.WIDE -> Unit
            ArcLayout.LARGE -> used += maxOf(line(SMALL_SP), MARK_DP) + GAP_DP
        }
        val height = heightDp.toFloat()
        // Optional rows in priority order; once one doesn't fit, none after
        // it is shown (a later, smaller row never jumps a dropped one).
        var room = true
        fun take(extra: Float): Boolean {
            room = room && used + extra <= height
            if (room) used += extra
            return room
        }
        // The badge carries meaning (Minimum Day, Perfect Day, a scheduled
        // pause), so it comes before any decoration.
        val showBadge = content.badge != null && take(GAP_DP + line(SMALL_SP))
        val arcRowHeight = if (layout == ArcLayout.NARROW) BAR_DP else GAP_DP + maxOf(line(SMALL_SP), BAR_DP)
        val showArcBar = content.arcPercent != null && take(arcRowHeight)
        val showArcRow = showArcBar && layout != ArcLayout.NARROW
        val hasHabits = content.habitsDone != null && (content.habitsTotal ?: 0) > 0
        val showHabitsBar = hasHabits && layout == ArcLayout.LARGE && take(BAR_DP)
        val showWordmark = layout == ArcLayout.LARGE &&
            textWidth(ArcWidgetPresenter.BRAND, SMALL_SP) + textWidth(content.dateLabel, SMALL_SP) + MARK_DP + 16f <= inner
        return ArcFit(layout, titleLines, showWordmark, showArcRow, showArcBar, showHabitsBar, showBadge)
    }
}
