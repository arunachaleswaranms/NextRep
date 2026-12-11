package com.nextrep.nextrep.widget

import com.nextrep.nextrep.widget.SnapshotFixture.DaySpec
import com.nextrep.nextrep.widget.SnapshotFixture.GENERATED
import com.nextrep.nextrep.widget.SnapshotFixture.activeDays
import com.nextrep.nextrep.widget.SnapshotFixture.json
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate

/**
 * Phase 13E2: every state of spec § 4.3 from synthetic snapshots, and the
 * date rules (A3, A16, A17): today's entry by date, never by position.
 */
class ArcWidgetPresenterTest {
    private fun present(text: String, today: LocalDate = GENERATED, marker: MarkerState = MarkerState.ABSENT) =
        ArcWidgetPresenter.present(ArcSnapshotParser.parse(text.toByteArray()), marker, today)

    private fun oneDay(spec: DaySpec) = activeDays().mapIndexed { i, (d, s) -> d to if (i == 0) spec else s }

    @Test
    fun activeDayShowsTitleCountsDateAndArcShare() {
        val c = present(json())
        assertEquals(ArcWidgetState.ACTIVE, c.state)
        assertEquals("Day 18 of 92", c.title)
        assertEquals("Day 18/92", c.titleCompact)
        assertEquals("4 of 6 habits today", c.detail)
        assertEquals("4/6 habits today", c.detailMid)
        assertEquals("4/6 habits", c.detailShort)
        assertTrue(c.detailEssential)
        assertEquals("Tue 8 Dec", c.dateLabel)
        assertEquals("8 Dec", c.dateShort)
        assertEquals(20, c.arcPercent)
        assertEquals("20% of Arc", c.arcPercentLabel)
        assertEquals(4, c.habitsDone)
        assertEquals(6, c.habitsTotal)
        assertNull(c.badge)
        assertEquals("NextRep. Tue 8 Dec. Day 18 of 92. 20% of Arc. 4 of 6 habits today.", c.contentDescription)
    }

    @Test
    fun forwardClockUsesThatDatesEntryNotTheFirst() {
        val c = present(json(), today = GENERATED.plusDays(3))
        assertEquals(ArcWidgetState.ACTIVE, c.state)
        assertEquals("Day 21 of 92", c.title)
        assertEquals("Fri 11 Dec", c.dateLabel)
        assertEquals(present(json(), today = GENERATED.plusDays(6)).title, "Day 24 of 92")
    }

    @Test
    fun rollbackBeforeGenerationAndPastTheHorizonAreStale() {
        for (today in listOf(GENERATED.minusDays(1), GENERATED.minusDays(30), GENERATED.plusDays(7), GENERATED.plusDays(400))) {
            val c = present(json(), today = today)
            assertEquals("$today", ArcWidgetState.STALE, c.state)
            assertEquals("Open NextRep to update", c.title)
            assertEquals("Last updated Tue 8 Dec", c.dateLabel)
            assertEquals("Updated 8 Dec", c.dateShort)
            assertNull(c.habitsDone)
            assertNull(c.arcPercent)
        }
    }

    @Test
    fun anyMarkerWithholdsTodaysCountsAndClaimsButNotThePause() {
        val spec = DaySpec(perfect = true, minimumDay = false, done = 6, total = 6, pauseScheduled = true)
        for (marker in listOf(MarkerState.PRESENT, MarkerState.UNKNOWN)) {
            val c = present(json(days = oneDay(spec)), marker = marker)
            assertEquals(ArcWidgetState.UNCERTAIN, c.state)
            assertEquals("Open NextRep to update", c.detail)
            assertNull(c.habitsDone)
            assertNull(c.habitsTotal)
            assertEquals("Pause starts tomorrow", c.badge)
            assertFalse(c.contentDescription.contains("6 of 6"))
            assertFalse(c.contentDescription.contains("Perfect"))
        }
        // Later dates in the horizon too: the marker isn't dated by the widget.
        assertEquals(ArcWidgetState.UNCERTAIN, present(json(), today = GENERATED.plusDays(2), marker = MarkerState.PRESENT).state)
        // Without a marker the same day is a Perfect Day.
        val clear = present(json(days = oneDay(spec)))
        assertEquals(ArcWidgetState.PAUSE_SCHEDULED, clear.state)
        assertEquals("Perfect Day ✓ · Pause starts tomorrow", clear.badge)
        assertTrue(clear.contentDescription.endsWith("6 of 6 habits today. Perfect Day. Pause starts tomorrow."))
    }

    @Test
    fun minimumAndPerfectDayBadges() {
        assertEquals("Minimum Day", present(json(days = oneDay(DaySpec(minimumDay = true)))).badge)
        assertEquals("Perfect Day ✓", present(json(days = oneDay(DaySpec(perfect = true, done = 6)))).badge)
        val none = present(json(days = oneDay(DaySpec(done = 0, total = 0))))
        assertEquals("No habits today", none.detail)
        assertEquals("No habits", none.detailShort)
        assertTrue(none.detailEssential)
    }

    @Test
    fun missingOrInvalidSnapshotIsUnavailable() {
        val missing = ArcWidgetPresenter.present(SnapshotRead.Missing, MarkerState.ABSENT, GENERATED)
        assertEquals(ArcWidgetState.UNAVAILABLE, missing.state)
        assertEquals("Open NextRep", missing.title)
        assertNull(missing.dateLabel)
        assertEquals(ArcWidgetState.UNAVAILABLE, present("{garbage").state)
        assertEquals(ArcWidgetState.UNAVAILABLE, present(json(format = 2)).state)
    }

    @Test
    fun needsUpdateWinsOverEverything() {
        val c = present(json(renderToken = "", blocked = "needsUpdate"), marker = MarkerState.PRESENT)
        assertEquals(ArcWidgetState.NEEDS_UPDATE, c.state)
        assertEquals("Open NextRep to finish updating", c.title)
    }

    @Test
    fun noArcAndSetupWithinAndPastTheHorizon() {
        val none = present(json(home = "none", sessionId = null))
        assertEquals(ArcWidgetState.NO_ARC, none.state)
        assertEquals("Start your Winter Arc", none.title)
        val setup = present(json(home = "setup", sessionId = null), today = GENERATED.plusDays(6))
        assertEquals(ArcWidgetState.SETUP, setup.state)
        assertEquals("Your setup is saved", setup.title)
        assertEquals("Open NextRep to start", setup.detail)
        assertEquals(ArcWidgetState.STALE, present(json(home = "none", sessionId = null), today = GENERATED.plusDays(7)).state)
        assertEquals(ArcWidgetState.STALE, present(json(home = "setup", sessionId = null), today = GENERATED.minusDays(1)).state)
    }

    @Test
    fun pausedNotStartedFinishedEndedAndNotParticipating() {
        val paused = present(json(days = oneDay(DaySpec(state = "paused", title = "Paused · Day 18 of 92"))))
        assertEquals(ArcWidgetState.PAUSED, paused.state)
        assertEquals("Resume in NextRep", paused.detail)
        assertEquals(20, paused.arcPercent)

        val notStarted = present(json(days = oneDay(DaySpec(state = "notStarted", title = "Starts Mon 14 Dec", dayNumber = 0))))
        assertEquals(ArcWidgetState.NOT_STARTED, notStarted.state)
        assertNull(notStarted.arcPercent)

        val finished = present(json(home = "completed", days = oneDay(DaySpec(state = "finished", title = "Arc complete", dayNumber = 92))))
        assertEquals(ArcWidgetState.COMPLETED, finished.state)
        assertEquals(100, finished.arcPercent)

        val ended = present(json(home = "ended", days = oneDay(DaySpec(state = "ended", title = "Arc ended"))))
        assertEquals(ArcWidgetState.ENDED, ended.state)
        assertEquals("Open NextRep to start again", ended.detail)

        val notJoined = present(json(days = oneDay(DaySpec(counts = false))))
        assertEquals(ArcWidgetState.NOT_PARTICIPATING, notJoined.state)
        assertEquals("Open NextRep", notJoined.detail)
        assertNull(notJoined.habitsDone)
    }

    @Test
    fun percentRoundsAndClamps() {
        assertEquals(0, ArcWidgetPresenter.percent(0, 92))
        assertEquals(1, ArcWidgetPresenter.percent(1, 92))
        assertEquals(50, ArcWidgetPresenter.percent(46, 92))
        assertEquals(100, ArcWidgetPresenter.percent(92, 92))
        assertEquals(100, ArcWidgetPresenter.percent(120, 92))
    }

    @Test
    fun datesAreEnglishWhateverTheLocale() {
        assertEquals("Tue 8 Dec", ArcDates.short(LocalDate.of(2026, 12, 8)))
        assertEquals("Sun 1 Mar", ArcDates.short(LocalDate.of(2026, 3, 1)))
        assertEquals("Thu 31 Dec", ArcDates.short(LocalDate.of(2026, 12, 31)))
    }
}
