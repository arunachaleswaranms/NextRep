package com.nextrep.nextrep.widget

import com.nextrep.nextrep.widget.SnapshotFixture.DaySpec
import com.nextrep.nextrep.widget.SnapshotFixture.GENERATED
import com.nextrep.nextrep.widget.SnapshotFixture.activeDays
import com.nextrep.nextrep.widget.SnapshotFixture.json
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Phase 13E2: size buckets, and rows dropped (never text shrunk) as the font scale grows. */
class ArcWidgetSizingTest {
    private val busy = ArcWidgetPresenter.present(
        ArcSnapshotParser.parse(
            json(days = activeDays().mapIndexed { i, (d, s) -> d to if (i == 0) DaySpec(minimumDay = true, pauseScheduled = true) else s })
                .toByteArray(),
        ),
        MarkerState.ABSENT,
        GENERATED,
    )

    @Test
    fun buckets() {
        assertEquals(ArcLayout.NARROW, ArcWidgetSizing.bucket(110, 50))
        assertEquals(ArcLayout.NARROW, ArcWidgetSizing.bucket(179, 99))
        assertEquals(ArcLayout.WIDE, ArcWidgetSizing.bucket(180, 50))
        assertEquals(ArcLayout.WIDE, ArcWidgetSizing.bucket(400, 99))
        assertEquals(ArcLayout.WIDE, ArcWidgetSizing.bucket(346, 105)) // Pixel 4 × 1
        assertEquals(ArcLayout.NARROW, ArcWidgetSizing.bucket(165, 105)) // Pixel 2 × 1
        assertEquals(ArcLayout.WIDE, ArcWidgetSizing.bucket(250, 119))
        assertEquals(ArcLayout.LARGE, ArcWidgetSizing.bucket(250, 120))
        assertEquals(ArcLayout.LARGE, ArcWidgetSizing.bucket(150, 180))
    }

    @Test
    fun roomyLargeShowsEverything() {
        val fit = ArcWidgetSizing.fit(busy, 300, 220, 1f)
        assertEquals(ArcLayout.LARGE, fit.layout)
        assertTrue(fit.showBadge && fit.showArcRow && fit.showArcBar && fit.showHabitsBar && fit.showWordmark)
        assertEquals(1, fit.titleLines)
    }

    @Test
    fun rowsDropInPriorityOrderAsTextGrows() {
        var previous = Int.MAX_VALUE
        for (scale in listOf(1f, 1.3f, 1.5f, 2f)) {
            val fit = ArcWidgetSizing.fit(busy, 300, 140, scale)
            val shown = listOf(fit.showBadge, fit.showArcRow, fit.showHabitsBar).count { it }
            assertTrue("scale $scale shows no more than smaller text", shown <= previous)
            previous = shown
            // Never a decoration without the meaning before it.
            if (fit.showArcRow) assertTrue(fit.showBadge)
            if (fit.showHabitsBar) assertTrue(fit.showArcRow)
        }
        val tight = ArcWidgetSizing.fit(busy, 300, 140, 2f)
        assertFalse(tight.showHabitsBar)
        // A Pixel 4 × 1 at the default scale: the wide layout with the Arc row.
        val pixelWide = ArcWidgetSizing.fit(
            ArcWidgetPresenter.present(ArcSnapshotParser.parse(json().toByteArray()), MarkerState.ABSENT, GENERATED),
            346,
            105,
            1f,
        )
        assertEquals(ArcLayout.WIDE, pixelWide.layout)
        assertTrue(pixelWide.showArcRow)
    }

    @Test
    fun narrowAtLargeScaleKeepsOnlyEssentials() {
        val fit = ArcWidgetSizing.fit(busy, 110, 50, 2f)
        assertEquals(ArcLayout.NARROW, fit.layout)
        assertFalse(fit.showBadge)
        assertFalse(fit.showArcBar)
        assertFalse(fit.showArcRow)
        assertFalse(fit.showHabitsBar)
    }

    @Test
    fun wideTitleWrapsToTwoLinesWhenItCannotFitBesideTheDate() {
        assertEquals(1, ArcWidgetSizing.fit(busy, 330, 80, 1f).titleLines)
        assertEquals(2, ArcWidgetSizing.fit(busy, 180, 110, 2f).titleLines)
    }

    @Test
    fun aTwoLineTitleThatCannotFitFallsBackToOneLine() {
        val fit = ArcWidgetSizing.fit(busy, 110, 50, 2f)
        assertEquals(1, fit.titleLines)
        assertFalse(fit.showDetail)
        assertTrue(fit.showDate)
    }

    @Test
    fun essentialRowsAreHiddenNotClippedAtLargeText() {
        // A Pixel 2 × 1 (165 × 96 dp) at 200 %: one title line and the
        // date (always: every render is dated); nothing else fits, so
        // nothing else is drawn.
        val pixelNarrow = ArcWidgetSizing.fit(busy, 165, 96, 2f)
        assertEquals(ArcLayout.NARROW, pixelNarrow.layout)
        assertEquals(1, pixelNarrow.titleLines)
        assertTrue(pixelNarrow.showDate)
        assertFalse(pixelNarrow.showDetail)
        assertFalse(pixelNarrow.showArcBar)
        // At 130 % the same size has room for all three essentials.
        val atScale13 = ArcWidgetSizing.fit(busy, 165, 96, 1.3f)
        assertEquals(1, atScale13.titleLines)
        assertTrue(atScale13.showDetail)
        assertTrue(atScale13.showDate)
    }

    @Test
    fun wideKeepsTheDateOnTheTitleRow() {
        // A 4 × 1 on a taller grid (346 × 105 dp) at 200 %: the date stays
        // beside the title, which takes two lines; the detail doesn't fit.
        val fit = ArcWidgetSizing.fit(busy, 346, 105, 2f)
        assertEquals(ArcLayout.WIDE, fit.layout)
        assertTrue(fit.showDate)
        assertEquals(2, fit.titleLines)
        assertFalse(fit.showDetail)
        // At 100 % everything fits on one row each.
        val roomy = ArcWidgetSizing.fit(busy, 346, 105, 1f)
        assertEquals(1, roomy.titleLines)
        assertTrue(roomy.showDetail)
        assertTrue(roomy.showDate)
    }

    @Test
    fun everyRenderIsDated() {
        val stale = busy.copy(dateLabel = "Last updated Fri 20 Nov")
        for (scale in listOf(1f, 1.3f, 2f)) {
            for ((w, h) in listOf(165 to 94, 346 to 94, 165 to 214, 346 to 214, 110 to 50)) {
                assertTrue("$w x $h at $scale", ArcWidgetSizing.fit(busy, w, h, scale).showDate)
                assertTrue("stale $w x $h at $scale", ArcWidgetSizing.fit(stale, w, h, scale).showDate)
            }
        }
    }

    @Test
    fun theDateWinsOverTheTitleWhenOnlyOneFits() {
        // A Pixel 2 × 1 at 200 % with a stale date: even its short form
        // fills it, so the title is left out rather than drawn clipped.
        val stale = busy.copy(
            dateLabel = "Last updated Fri 20 Nov",
            dateShort = "Updated 20 Nov",
            title = "Open NextRep to update",
            detail = null,
        )
        val fit = ArcWidgetSizing.fit(stale, 165, 94, 2f)
        assertTrue(fit.showDate)
        assertTrue(fit.shortDate)
        assertEquals(2, fit.dateLines)
        assertFalse(fit.showTitle)
        assertFalse(fit.showDetail)
        assertFalse(fit.showBadge)
        // A short date leaves room for the title's first line.
        val active = ArcWidgetSizing.fit(busy, 165, 94, 2f)
        assertTrue(active.showTitle)
        assertTrue(active.showDate)
        // Without a date (unavailable, needs update) the title always shows.
        assertTrue(ArcWidgetSizing.fit(busy.copy(dateLabel = null), 110, 40, 2f).showTitle)
        // Every size at 100 % shows both, with the full date.
        for ((w, h) in listOf(165 to 94, 346 to 94, 165 to 214)) {
            assertTrue(ArcWidgetSizing.fit(stale, w, h, 1f).showTitle)
            assertFalse(ArcWidgetSizing.fit(stale, w, h, 1f).shortDate)
        }
    }

    @Test
    fun longDatesAndBadgesTakeTwoLinesInsteadOfBeingCut() {
        // A Pixel 2 × 2 (165 × 214 dp) at 100 %.
        val stale = busy.copy(dateLabel = "Last updated Fri 20 Nov")
        assertEquals(2, ArcWidgetSizing.fit(stale, 165, 214, 1f).dateLines)
        assertEquals(1, ArcWidgetSizing.fit(busy, 165, 214, 1f).dateLines)
        val both = busy.copy(badge = "Perfect Day ✓ · Minimum Day")
        val fit = ArcWidgetSizing.fit(both, 165, 214, 1f)
        assertTrue(fit.showBadge)
        assertEquals(2, fit.badgeLines)
        assertEquals(1, ArcWidgetSizing.fit(both, 346, 214, 1f).badgeLines)
    }

    @Test
    fun noOptionalRowJumpsAHiddenEssentialRow() {
        // The sizes a Pixel launcher reports for a 4 × 1 and a 2 × 1. At
        // 200 % the detail doesn't fit, and then neither may the smaller
        // Arc row below it.
        for ((w, h) in listOf(346f to 94.9f, 165f to 94.9f)) {
            val fit = ArcWidgetSizing.fit(busy, w.toInt(), h.toInt(), 2f)
            assertFalse("$w x $h", fit.showDetail)
            assertFalse("$w x $h", fit.showArcBar)
            assertFalse("$w x $h", fit.showArcRow)
            assertFalse("$w x $h", fit.showBadge)
        }
    }

    @Test
    fun theShortDetailIsUsedWhenTheLongOneWouldBeCut() {
        assertTrue(ArcWidgetSizing.fit(busy, 165, 94, 1f).shortDetail)
        // A Pixel 2 × 2 (165 × 214 dp): the long form fits at 100 %, not at 200 %.
        assertFalse(ArcWidgetSizing.fit(busy, 165, 214, 1f).shortDetail)
        assertTrue(ArcWidgetSizing.fit(busy, 165, 214, 2f).shortDetail)
        assertFalse(ArcWidgetSizing.fit(busy, 346, 214, 2f).shortDetail)
    }

    @Test
    fun theLargeLayoutAlwaysKeepsItsDateHeader() {
        val fit = ArcWidgetSizing.fit(busy, 165, 214, 2f)
        assertEquals(ArcLayout.LARGE, fit.layout)
        assertTrue(fit.showDate)
        assertTrue(fit.showDetail)
    }

    @Test
    fun aStateWithoutDetailOrDateHidesNeither() {
        val bare = busy.copy(detail = null, dateLabel = null)
        val fit = ArcWidgetSizing.fit(bare, 346, 105, 1f)
        assertFalse(fit.showDetail)
        assertFalse(fit.showDate)
    }

    @Test
    fun theSpokenSummaryNamesOnlyTheRowsShown() {
        val roomy = ArcWidgetSizing.fit(busy, 300, 220, 1f)
        assertEquals(busy.contentDescription, ArcWidgetPresenter.spoken(busy, roomy))
        assertTrue(ArcWidgetPresenter.spoken(busy, roomy).contains("20% of Arc"))
        assertTrue(ArcWidgetPresenter.spoken(busy, roomy).contains("Minimum Day"))
        val tight = ArcWidgetSizing.fit(busy, 110, 50, 2f)
        val said = ArcWidgetPresenter.spoken(busy, tight)
        assertEquals("NextRep. Tue 8 Dec. Day 18 of 92. 4 of 6 habits today.", said)
        // A size with no room for the Arc row never speaks its share.
        val short = ArcWidgetSizing.fit(busy, 300, 60, 1f)
        assertFalse(short.showArcBar)
        assertFalse(ArcWidgetPresenter.spoken(busy, short).contains("% of Arc"))
    }
}
