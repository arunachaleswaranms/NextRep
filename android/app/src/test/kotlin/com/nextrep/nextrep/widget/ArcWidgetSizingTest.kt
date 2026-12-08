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
        assertEquals(ArcLayout.LARGE, ArcWidgetSizing.bucket(250, 100))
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
        assertEquals(2, ArcWidgetSizing.fit(busy, 180, 80, 2f).titleLines)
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
        // The 13E2 emulator case: a 2 × 1 cell of 165 × 99 dp keeps the
        // title, habits and date but has no room for the Arc row.
        val pixel = ArcWidgetSizing.fit(busy, 165, 99, 1f)
        assertFalse(pixel.showArcRow)
        assertFalse(ArcWidgetPresenter.spoken(busy, pixel).contains("% of Arc"))
    }
}
