package com.nextrep.nextrep.widget

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Phase 13E2 review, F1: essential information survives large text before
 * any decoration does.
 *
 * Text is measured with Roboto's advance widths scaled linearly, as
 * Android 7–13 scale it ([RobotoMetrics]); Android 14+ scales large text
 * less, so these sizes are the worst case. The device evidence
 * (docs/PHASE_13E2.md, review corrections, F1) checks the same renders on
 * the emulators.
 */
class ArcWidgetSizingTest {
    private val states = SizingStates.all
    private val scales = listOf(1f, 1.3f, 2f)

    /** The sizes the Pixel launcher (API 31–36 emulators) reports, in dp. */
    private val pixel = linkedMapOf(
        "2x1" to (165f to 94.9f),
        "4x1" to (346f to 94.9f),
        "2x2" to (165f to 214f),
        "4x2" to (346f to 214f),
    )

    /** The same cells with Display size "Larger" (density 440 → 520): about 0.85 of each. */
    private val largerDisplay = linkedMapOf(
        "2x1" to (142f to 80f),
        "4x1" to (296f to 80f),
        "2x2" to (142f to 182f),
        "4x2" to (296f to 182f),
    )

    private fun fit(state: String, size: Pair<Float, Float>, scale: Float) =
        ArcWidgetSizing.fit(states.getValue(state), size.first, size.second, RobotoMetrics(scale))

    /** What a reader sees, row by row, for the assertions' messages. */
    private fun shown(f: ArcFit) = listOfNotNull(
        f.date.takeIf { f.showDate },
        f.title.takeIf { f.showTitle },
        f.detail.takeIf { f.showDetail },
    ).joinToString(" | ")

    private fun assertEssentials(label: String, content: ArcWidgetContent, f: ArcFit) {
        assertTrue("$label complete: ${shown(f)}", f.complete)
        assertTrue("$label title shown", f.showTitle)
        assertEquals("$label dated", content.dateLabel != null, f.showDate)
        if (content.detailEssential) assertTrue("$label counts or their message shown", f.showDetail)
        // Today's counts, when the state has them, are on the widget in figures.
        val done = content.habitsDone
        val total = content.habitsTotal
        if (done != null && total != null && total > 0) {
            assertTrue("$label shows $done of $total: ${f.detail}", f.detail!!.startsWith("$done/$total") || f.detail.startsWith("$done of $total"))
        }
        // The Arc day and its total stay in figures.
        if (content.title.startsWith("Day ")) assertTrue("$label day line: ${f.title}", f.title.matches(Regex("Day \\d+( of |/)\\d+")))
    }

    @Test
    fun everyStateKeepsItsEssentialsOnEveryPixelSizeAtOneTwoAndTwoTimesText() {
        for (scale in scales) {
            for ((name, size) in pixel) {
                for ((state, content) in states) {
                    assertEssentials("$state $name at $scale", content, fit(state, size, scale))
                }
            }
        }
    }

    @Test
    fun aLargerDisplaySizeKeepsTheEssentialsUpToOnePointThreeTimesText() {
        for (scale in listOf(1f, 1.3f)) {
            for ((name, size) in largerDisplay) {
                for ((state, content) in states) {
                    assertEssentials("$state $name larger display at $scale", content, fit(state, size, scale))
                }
            }
        }
        // At 2× text the two-row cells still hold everything…
        for (name in listOf("2x2", "4x2")) {
            for ((state, content) in states) assertEssentials("$state $name larger display at 2", content, fit(state, largerDisplay.getValue(name), 2f))
        }
    }

    @Test
    fun theOneRowCellsOfALargerDisplayAtTwoTimesTextHoldTwoRows() {
        // 142 × 80 dp and 296 × 80 dp hold two rows of 24 sp text plus
        // padding, not three. The 4 × 1 puts the date beside the counts
        // (the final compact fallback) and is complete; the 2 × 1 can't
        // (ArcWidgetCompactFallbackTest measures why): the counts are given
        // up and recorded for the owner's decision (E2-G2). The date and
        // the day line still show, whole, and nothing is drawn clipped.
        val wide = fit("active", largerDisplay.getValue("4x1"), 2f)
        assertTrue(wide.complete)
        assertTrue(wide.dateInline)
        assertEquals("4/6 habits", wide.detail)
        val narrow = fit("active", largerDisplay.getValue("2x1"), 2f)
        assertFalse(narrow.complete)
        assertTrue(narrow.showDate)
        assertTrue(narrow.showTitle)
        assertEquals("Day 18/92", narrow.title)
        assertFalse(narrow.showDetail)
        for (f in listOf(wide, narrow)) assertFalse(f.showArcBar || f.showBadge || f.showHabitsBar || f.showWordmark)
    }

    @Test
    fun theCompactFormsAreUsedOnlyWhereTheFullOnesDoNotFit() {
        // A Pixel 2 × 1 at 100 %: every word in full, normal padding, the mark.
        val roomy = fit("active", pixel.getValue("2x1"), 1f)
        assertFalse(roomy.compactPadding)
        assertTrue(roomy.showMark)
        assertEquals("Day 18 of 92", roomy.title)
        assertEquals("4 of 6 habits today", roomy.detail)
        assertEquals("Tue 8 Dec", roomy.date)
        assertEquals(ArcWidgetSizing.TITLE_SP_NARROW, roomy.titleSp)
        // At 130 %: decoration goes first (padding, the mark, font padding);
        // the words stay whole.
        val mid = fit("active", pixel.getValue("2x1"), 1.3f)
        assertTrue(mid.compactPadding)
        assertFalse(mid.showMark)
        assertEquals("Day 18 of 92", mid.title)
        assertEquals("4 of 6 habits today", mid.detail)
        assertEquals("Tue 8 Dec", mid.date)
        // At 200 %: the 12 sp style the date already uses, and the counts
        // in fewer characters, the only row whose full wording would need a
        // second line.
        val tight = fit("active", pixel.getValue("2x1"), 2f)
        assertEquals("Day 18 of 92", tight.title)
        assertEquals("4/6 habits", tight.detail)
        assertEquals("Tue 8 Dec", tight.date)
        assertEquals(ArcWidgetSizing.SMALL_SP, tight.titleSp)
        // Where the room is height, not width, every row keeps its full wording.
        val wide = fit("active", pixel.getValue("4x1"), 2f)
        assertTrue(wide.compactPadding)
        assertEquals("Day 18 of 92", wide.title)
        assertEquals("4 of 6 habits today", wide.detail)
        assertEquals("Tue 8 Dec", wide.date)
        // The shortest forms only where nothing longer fits (a larger display size).
        val smallest = fit("active", largerDisplay.getValue("2x1"), 1.3f)
        assertTrue(smallest.complete)
    }

    @Test
    fun decorationIsNeverShownWhileMeaningIsMissing() {
        for (scale in scales) {
            for ((name, size) in pixel + largerDisplay.mapKeys { "larger ${it.key}" }) {
                for ((state, content) in states) {
                    val f = fit(state, size, scale)
                    val decoration = f.showArcBar || f.showArcRow || f.showHabitsBar || f.showWordmark
                    if (decoration) {
                        assertTrue("$state $name $scale: complete before decoration", f.complete)
                        if (content.badge != null) assertTrue("$state $name $scale: the badge before decoration", f.showBadge)
                        if (!content.detailEssential && content.detail != null) {
                            assertTrue("$state $name $scale: guidance before decoration", f.showDetail)
                        }
                    }
                    if (f.showHabitsBar) assertTrue(f.showArcBar)
                }
            }
        }
    }

    @Test
    fun theTextScaleIsNeverReducedAndTypeNeverGoesBelowTwelveSp() {
        for (layout in ArcLayout.values()) {
            val styles = ArcWidgetSizing.styles(layout)
            assertTrue(styles.all { it.titleSp >= ArcWidgetSizing.SMALL_SP && it.detailSp >= ArcWidgetSizing.SMALL_SP })
            // Roomiest first: type only ever steps down, after the wording.
            assertEquals(ArcWidgetSizing.baseTitleSp(layout), styles.first().titleSp)
            assertFalse(styles.first().compact)
            val firstSmaller = styles.indexOfFirst { it.titleSp < ArcWidgetSizing.baseTitleSp(layout) }
            if (firstSmaller >= 0) {
                assertTrue(styles.take(firstSmaller).any { it.title == Wording.SHORT && it.detail == Wording.SHORT && it.date == Wording.SHORT })
            }
        }
    }

    @Test
    fun staleAndUncertainNeverShowACountAndStayIntelligible() {
        for (scale in scales) {
            for ((name, size) in pixel) {
                val stale = fit("stale", size, scale)
                assertTrue("$name $scale", stale.showDate && stale.showTitle)
                assertTrue("stale date says when it was updated: ${stale.date}", stale.date!!.contains("pdated"))
                assertTrue(stale.title in setOf(ArcWidgetPresenter.OPEN_TO_UPDATE, ArcWidgetPresenter.OUT_OF_DATE))
                assertFalse(stale.showDetail)
                assertFalse(stale.showArcBar || stale.showHabitsBar)

                val uncertain = fit("uncertain", size, scale)
                assertTrue("$name $scale", uncertain.showDetail)
                assertTrue(
                    uncertain.detail in setOf(
                        ArcWidgetPresenter.OPEN_TO_UPDATE,
                        ArcWidgetPresenter.OPEN_APP_TO_UPDATE,
                        ArcWidgetPresenter.OPEN_APP,
                    ),
                )
                assertFalse(uncertain.showHabitsBar)
            }
        }
        // Never "Open N…": the stale large layout at 200 % keeps whole words.
        val large = fit("stale", pixel.getValue("2x2"), 2f)
        assertTrue(large.complete)
        assertTrue(large.titleLines >= 1)
    }

    @Test
    fun pausedSetupCompletedEndedAndUnavailableAreReadableWithoutSpeech() {
        for (scale in scales) {
            for ((name, size) in pixel) {
                for (state in listOf("paused", "setup", "completed", "ended", "unavailable", "needsUpdate", "noArc", "notStarted")) {
                    val f = fit(state, size, scale)
                    assertTrue("$state $name $scale", f.complete && f.showTitle)
                }
                assertTrue(fit("paused", size, scale).title.startsWith("Paused after Day 18"))
                assertTrue(fit("ended", size, scale).title.startsWith("Ended early · Day 40"))
            }
        }
    }

    @Test
    fun bucketsAreUnchanged() {
        assertEquals(ArcLayout.NARROW, ArcWidgetSizing.bucket(110f, 50f))
        assertEquals(ArcLayout.NARROW, ArcWidgetSizing.bucket(165f, 105f))
        assertEquals(ArcLayout.WIDE, ArcWidgetSizing.bucket(180f, 50f))
        assertEquals(ArcLayout.WIDE, ArcWidgetSizing.bucket(346f, 105f))
        assertEquals(ArcLayout.WIDE, ArcWidgetSizing.bucket(250f, 119f))
        assertEquals(ArcLayout.LARGE, ArcWidgetSizing.bucket(250f, 120f))
        assertEquals(ArcLayout.LARGE, ArcWidgetSizing.bucket(150f, 180f))
    }

    @Test
    fun aRoomyLargeWidgetShowsEverythingInFull() {
        val f = fit("busyBadges", 346f to 260f, 1f)
        assertEquals(ArcLayout.LARGE, f.layout)
        assertFalse(f.compactPadding)
        assertTrue(f.showBadge && f.showArcRow && f.showArcBar && f.showHabitsBar && f.showWordmark)
        assertEquals("Day 18 of 92", f.title)
        assertEquals("6 of 6 habits today", f.detail)
    }

    @Test
    fun belowEveryStyleTheDateComesFirstThenTheTitleNeverClipped() {
        // 110 × 40 dp, the provider's minimum, at 200 %: nothing holds three
        // rows. The date is kept, then whatever else fits whole.
        val tiny = fit("active", 110f to 40f, 2f)
        assertFalse(tiny.complete)
        assertTrue(tiny.showDate)
        assertFalse(tiny.showBadge || tiny.showArcBar || tiny.showHabitsBar)
        // Undated states keep their message.
        assertTrue(fit("unavailable", 110f to 40f, 1f).showTitle)
    }

    @Test
    fun compactWordingOnlyChangesNotation() {
        val active = states.getValue("active")
        assertEquals("Day 18 of 92", active.title)
        assertEquals("Day 18/92", active.titleCompact)
        assertEquals("Paused after Day 18/92", states.getValue("paused").titleCompact)
        assertEquals("Ended early · Day 40/92", states.getValue("ended").titleCompact)
        // A title without the entry's own "Day N of T" is kept as it is.
        assertEquals("Winter Arc complete", states.getValue("completed").titleCompact)
        assertEquals("Starts in 3 days", states.getValue("notStarted").titleCompact)
        assertNotEquals(active.detail, active.detailShort)
    }

    @Test
    fun theSpokenSummaryKeepsTheFullWordingAtEverySize() {
        val busy = states.getValue("busyBadges")
        val roomy = fit("busyBadges", 346f to 260f, 1f)
        assertEquals(busy.contentDescription, ArcWidgetPresenter.spoken(busy, roomy))
        val tight = fit("busyBadges", pixel.getValue("2x1"), 2f)
        assertEquals("NextRep. Tue 8 Dec. Day 18 of 92. 6 of 6 habits today.", ArcWidgetPresenter.spoken(busy, tight))
    }

    /**
     * An independent sum of the large layout's rows (res/layout/arc_widget_large.xml):
     * the header (the mark, the date and the wordmark on one row), then the
     * title, detail, badge, Arc row and habits bar with their top margins.
     */
    private fun largeHeight(f: ArcFit, m: RobotoMetrics): Float {
        fun h(lines: Int, sp: Float) = m.lineHeight(sp) + (lines - 1) * m.lineStep(sp)
        val small = ArcWidgetSizing.SMALL_SP
        var header = 18f
        if (f.showDate) header = maxOf(header, h(f.dateLines, small))
        if (f.showWordmark) header = maxOf(header, h(1, small))
        var used = header + 3f + h(f.titleLines, f.titleSp)
        if (f.showDetail) used += 3f + h(f.detailLines, f.detailSp)
        if (f.showBadge) used += 3f + h(f.badgeLines, small)
        if (f.showArcRow) used += 3f + maxOf(h(1, small), 6f)
        if (f.showHabitsBar) used += 10f
        return used
    }

    @Test
    fun theLargeLayoutsRowsFitTheirHeightIncludingTheHeaderAtEveryScale() {
        // Linear scales (Android 7–13) and Android 14+'s non-linear 2x,
        // where the full style (with the wordmark) is chosen at 2x2.
        val sizes = listOf(165f to 214f, 346f to 214f, 142f to 182f, 296f to 182f, 165f to 140f)
        val metrics = listOf(1f, 1.15f, 1.3f, 1.5f, 2f).map { "$it" to RobotoMetrics(it) } + ("2 non-linear" to RobotoMetrics.nonLinear2x())
        for ((scale, m) in metrics) {
            for ((w, h) in sizes) {
                for ((state, content) in states) {
                    val f = ArcWidgetSizing.fit(content, w, h, m)
                    if (f.layout != ArcLayout.LARGE || f.style.compact || !f.complete) continue
                    val room = h - 2 * ArcWidgetSizing.PADDING_V_DP
                    assertTrue("$state ${w}x$h at $scale: ${largeHeight(f, m)} of $room, ${shown(f)}", largeHeight(f, m) <= room + 0.01f)
                }
            }
        }
    }

    @Test
    fun withoutADateTheWordmarkIsGivenUpBeforeTheTitleIsSqueezed() {
        // Found on the API 36 emulator at 2x text (2x2, "needs update"): the
        // header was counted as the 18 dp mark while the wordmark made it
        // about 32 dp, and the title's last line was cut.
        val m = RobotoMetrics.nonLinear2x()
        for (state in listOf("needsUpdate", "unavailable")) {
            val f = ArcWidgetSizing.fit(states.getValue(state), 165f, 214f, m)
            assertTrue(state, f.complete)
            if (!f.style.compact) assertTrue(state, largeHeight(f, m) <= 214f - 2 * ArcWidgetSizing.PADDING_V_DP)
        }
    }
}
