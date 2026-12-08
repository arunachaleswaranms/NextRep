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
 * 1. The title (the day line or the state's message), on two lines if it
 *    needs them and they fit.
 * 2. The detail (today's habits or the state's guidance). In the wide
 *    layout the date leaves the title's row first if that lets the title
 *    fit on one line and the detail below it.
 * 3. The date (its own row when narrow, the title's row when wide, the
 *    header when large).
 * 4. Then, only if 1–3 are all shown and while they fit, the badge line
 *    (Minimum Day, Perfect Day, a scheduled pause), the Arc row (bar and
 *    "20% of Arc") and the habits bar; once one is dropped, so is every
 *    row after it.
 *
 * Only very large text in the smallest sizes hides 2 or 3 (a 2 × 1 at
 * 200 %): the spoken summary still says them ([ArcWidgetPresenter.spoken]).
 */
internal data class ArcFit(
    val layout: ArcLayout,
    val titleLines: Int,
    val showDetail: Boolean,
    /** The detail's short form ("4/6 today"): always when narrow, else when the long one would be cut. */
    val shortDetail: Boolean,
    val showDate: Boolean,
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
    private const val REGULAR_CHAR_WIDTH = 0.5f // the same for regular weight (measured ≈ 0.46)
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
        val height = heightDp.toFloat()
        val header = maxOf(line(SMALL_SP), MARK_DP) + GAP_DP
        val shortDetail = layout == ArcLayout.NARROW ||
            (content.detail?.length ?: 0) * DETAIL_SP * scale * REGULAR_CHAR_WIDTH > inner

        // Rows 1–3 for one placement of the wide layout's date.
        class Plan(val titleLines: Int, val used: Float, val showDetail: Boolean, val showDate: Boolean)
        fun essentials(dateOnTitleRow: Boolean): Plan {
            val titleRoom = when (layout) {
                ArcLayout.WIDE -> inner - MARK_DP - (if (dateOnTitleRow) textWidth(content.dateLabel, SMALL_SP) + 8f else 0f)
                else -> inner
            }.coerceAtLeast(40f)
            var used = PADDING_DP + if (layout == ArcLayout.LARGE) header else 0f
            var titleLines = if (textWidth(content.title, titleSp) <= titleRoom) 1 else 2
            if (titleLines == 2 && used + line(titleSp) * 2 > height) titleLines = 1
            used += line(titleSp) * titleLines
            val detailCost = GAP_DP + line(DETAIL_SP)
            val showDetail = content.detail != null && used + detailCost <= height
            if (showDetail) used += detailCost
            val showDate = content.dateLabel != null && when (layout) {
                ArcLayout.NARROW -> (used + GAP_DP + line(SMALL_SP) <= height).also { if (it) used += GAP_DP + line(SMALL_SP) }
                ArcLayout.WIDE -> dateOnTitleRow
                ArcLayout.LARGE -> true
            }
            return Plan(titleLines, used, showDetail, showDate)
        }
        val plan = essentials(dateOnTitleRow = true).let { first ->
            if (layout != ArcLayout.WIDE || content.detail == null || first.showDetail) {
                first
            } else {
                essentials(dateOnTitleRow = false).takeIf { it.showDetail } ?: first
            }
        }
        val titleLines = plan.titleLines
        var used = plan.used
        // Optional rows in priority order; once one doesn't fit, none after
        // it is shown (a later, smaller row never jumps a dropped one), and
        // none at all once an essential row is hidden.
        var room = plan.showDetail == (content.detail != null) && plan.showDate == (content.dateLabel != null)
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
        return ArcFit(layout, titleLines, plan.showDetail, shortDetail, plan.showDate, showWordmark, showArcRow, showArcBar, showHabitsBar, showBadge)
    }
}
