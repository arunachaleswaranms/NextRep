package com.nextrep.nextrep.widget

import org.junit.Assert.assertEquals
import org.junit.Test
import java.time.Instant
import java.time.ZoneId
import java.time.ZonedDateTime

/** Phase 13E2: the midnight re-render fires just after the next local midnight, DST included. */
class MidnightAlarmTest {
    private fun next(local: String, zone: String): Instant =
        MidnightAlarm.next(ZonedDateTime.of(java.time.LocalDateTime.parse(local), ZoneId.of(zone)))

    @Test
    fun ordinaryDay() {
        assertEquals(Instant.parse("2026-12-08T18:30:01Z"), next("2026-12-08T15:00", "Asia/Kolkata"))
        assertEquals(Instant.parse("2026-12-09T05:00:01Z"), next("2026-12-08T23:59:59", "America/New_York"))
        assertEquals(Instant.parse("2026-12-09T00:00:01Z"), next("2026-12-08T00:00", "UTC"))
    }

    @Test
    fun yearEnd() {
        assertEquals(Instant.parse("2027-01-01T00:00:01Z"), next("2026-12-31T12:00", "UTC"))
    }

    @Test
    fun daylightSavingDays() {
        // Spring forward in New York (2026-03-08): the next midnight is still EST.
        assertEquals(Instant.parse("2026-03-09T04:00:01Z"), next("2026-03-08T12:00", "America/New_York"))
        assertEquals(Instant.parse("2026-03-08T05:00:01Z"), next("2026-03-07T12:00", "America/New_York"))
        // A zone whose DST change happens at midnight: the date starts at 01:00 (UTC+3).
        assertEquals(Instant.parse("2026-03-28T22:00:01Z"), next("2026-03-28T12:00", "Asia/Beirut"))
    }
}
