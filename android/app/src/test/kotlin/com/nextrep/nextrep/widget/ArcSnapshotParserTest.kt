package com.nextrep.nextrep.widget

import com.nextrep.nextrep.widget.SnapshotFixture.DaySpec
import com.nextrep.nextrep.widget.SnapshotFixture.GENERATED
import com.nextrep.nextrep.widget.SnapshotFixture.activeDays
import com.nextrep.nextrep.widget.SnapshotFixture.json
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test

/** Phase 13E2: the snapshot contract is checked, never trusted (spec § 5.2). */
class ArcSnapshotParserTest {
    private fun read(text: String) = ArcSnapshotParser.parse(text.toByteArray())

    private fun assertRefused(text: String, why: String) {
        val r = read(text)
        assertTrue("$why: expected Invalid, got $r", r is SnapshotRead.Invalid)
    }

    @Test
    fun buildersShapeIsAccepted() {
        val s = SnapshotFixture.valid(json())
        assertEquals(GENERATED, s.generatedOn)
        assertEquals(ArcSnapshot.Home.ACTIVE, s.home)
        assertEquals(7, s.days.size)
        assertEquals(4, s.days[0].habitsDone)
        assertEquals(1765180800L, s.days[0].water!!.stamp)
        assertNull(s.days[1].water!!.stamp)
        assertFalse(s.needsUpdate)
    }

    @Test
    fun noArcAndSetupHaveNoDatesAndNoSession() {
        assertEquals(ArcSnapshot.Home.NONE, SnapshotFixture.valid(json(home = "none", sessionId = null)).home)
        assertEquals(ArcSnapshot.Home.SETUP, SnapshotFixture.valid(json(home = "setup", sessionId = null)).home)
        assertRefused(json(home = "none", sessionId = 3), "session on none")
        assertRefused(json(home = "setup", sessionId = null, days = activeDays()), "dates on setup")
        assertRefused(json(home = "active", sessionId = null), "Arc home without session")
    }

    @Test
    fun missingSnapshotIsMissing() {
        assertEquals(SnapshotRead.Missing, ArcSnapshotParser.parse(null))
    }

    @Test
    fun malformedTruncatedAndEmptyAreRefused() {
        val good = json()
        assertRefused("", "empty")
        assertRefused(good.substring(0, good.length / 2), "truncated")
        assertRefused(good.dropLast(1), "unterminated")
        assertRefused("$good x", "trailing data")
        assertRefused(good.replace("\"format\":1", "\"format\":1.0"), "fraction")
        assertRefused(good.replace("\"format\":1", "\"format\":1e0"), "exponent")
        assertRefused("[]", "array root")
    }

    @Test
    fun oversizedAndNonUtf8AreRefused() {
        val padded = ByteArray(ArcSnapshot.MAX_BYTES + 1) { ' '.code.toByte() }
        assertEquals(SnapshotRead.Invalid("oversized"), ArcSnapshotParser.parse(padded))
        val bad = json().toByteArray().also { it[10] = 0xC3.toByte(); it[11] = 0x28 }
        assertTrue(ArcSnapshotParser.parse(bad) is SnapshotRead.Invalid)
    }

    @Test
    fun unknownFormatAndUnknownWordsAreRefused() {
        assertRefused(json(format = 2), "format 2")
        assertRefused(json(format = 0), "format 0")
        assertRefused(json().replace("\"home\":\"active\"", "\"home\":\"winter\""), "home word")
        assertRefused(json().replaceFirst("\"state\":\"inProgress\"", "\"state\":\"frozen\""), "state word")
        assertRefused(json(blocked = "later"), "blocked word")
    }

    @Test
    fun unknownMissingAndDuplicateFieldsAreRefused() {
        val good = json()
        assertRefused(good.replace("\"format\":1,", "\"format\":1,\"extra\":true,"), "unknown top field")
        assertRefused(good.replace("\"renderToken\":null,", ""), "missing top field")
        assertRefused(good.replace("\"format\":1,", "\"format\":1,\"format\":1,"), "duplicate key")
        assertRefused(good.replaceFirst("\"pauseScheduled\":false,", ""), "missing day field")
        assertRefused(good.replaceFirst("\"pauseScheduled\":false,", "\"pauseScheduled\":false,\"note\":\"x\","), "unknown day field")
        assertRefused(good.replaceFirst("\"unit\":\"glasses\",", ""), "missing water field")
    }

    @Test
    fun wrongTypesAreRefused() {
        val good = json()
        assertRefused(good.replace("\"sessionId\":7", "\"sessionId\":\"7\""), "string session")
        assertRefused(good.replaceFirst("\"dayNumber\":18", "\"dayNumber\":\"18\""), "string day number")
        assertRefused(good.replaceFirst("\"pauseScheduled\":false", "\"pauseScheduled\":0"), "number boolean")
        assertRefused(good.replaceFirst("\"habitsDone\":4", "\"habitsDone\":true"), "boolean count")
        assertRefused(good.replace("\"days\":[", "\"days\":{\"a\":[").replace("]}", "]}}"), "object days")
    }

    @Test
    fun datesMustBeConsecutiveFromGenerationWithoutGapsOrDuplicates() {
        val days = activeDays()
        assertRefused(json(days = days.reversed()), "reversed")
        assertRefused(json(days = listOf(days[0], days[0]) + days.drop(2)), "duplicate date")
        assertRefused(json(days = days.take(3) + days.drop(4) + (GENERATED.plusDays(7) to DaySpec())), "gap")
        assertRefused(json(days = days.drop(1) + (GENERATED.plusDays(7) to DaySpec())), "first entry is not generatedOn")
        assertRefused(json(days = days.take(6)), "six dates")
        assertRefused(json(days = days + (GENERATED.plusDays(7) to DaySpec())), "eight dates")
        assertRefused(json().replace("\"generatedOn\":\"2026-12-08\"", "\"generatedOn\":\"2026-02-30\""), "impossible date")
        assertRefused(json().replace("\"generatedOn\":\"2026-12-08\"", "\"generatedOn\":\"20261208\""), "compact date")
    }

    @Test
    fun countsAreAllOrNothingAndOnlyOnChallengeDays() {
        val good = json()
        assertRefused(good.replaceFirst("\"perfect\":false", "\"perfect\":null"), "partial counts")
        assertRefused(good.replaceFirst("\"habitsDone\":4", "\"habitsDone\":7"), "done above total")
        assertRefused(good.replaceFirst("\"habitsTotal\":6", "\"habitsTotal\":101"), "total above cap")
        val paused = activeDays().mapIndexed { i, (d, spec) -> d to if (i == 0) spec.copy(state = "paused") else spec }
        // The builder never sets counts on a paused date; the fixture keeps them only for inProgress.
        val withCounts = json(days = paused).replaceFirst(
            "\"state\":\"paused\",\"title\":\"Day 18 of 92\",\"dayNumber\":18,\"totalDays\":92,\"habitsDone\":null,\"habitsTotal\":null,\"minimumDay\":null,\"perfect\":null",
            "\"state\":\"paused\",\"title\":\"Day 18 of 92\",\"dayNumber\":18,\"totalDays\":92,\"habitsDone\":1,\"habitsTotal\":2,\"minimumDay\":false,\"perfect\":false",
        )
        assertRefused(withCounts, "counts on a paused date")
        assertRefused(good.replaceFirst("\"dayNumber\":18", "\"dayNumber\":0"), "challenge day 0")
        assertRefused(good.replaceFirst("\"dayNumber\":18", "\"dayNumber\":93"), "day past total")
    }

    @Test
    fun waterStampOnlyOnTheGenerationDate() {
        val good = json()
        assertRefused(good.replaceFirst("\"stamp\":1765180800", "\"stamp\":null"), "no stamp on day 0")
        assertRefused(good.replaceFirst("\"stamp\":null", "\"stamp\":5"), "stamp on a later date")
        assertRefused(good.replaceFirst("\"stamp\":1765180800", "\"stamp\":-1"), "negative stamp")
    }

    @Test
    fun titlesAreBoundedAndPrintable() {
        assertRefused(json().replaceFirst("Day 18 of 92", ""), "empty title")
        assertRefused(json().replaceFirst("Day 18 of 92", "x".repeat(65)), "long title")
        assertRefused(json().replaceFirst("Day 18 of 92", "Day\\n18"), "control character")
    }

    @Test
    fun renderTokenAndBlockedFollowTheContract() {
        val token = "AbCdEfGhIjKlMnOpQrStUv"
        assertEquals(22, token.length)
        assertTrue(read(json(renderToken = token)) is SnapshotRead.Valid)
        assertRefused(json(renderToken = "short"), "short token")
        assertRefused(json(renderToken = ""), "empty token without blocked")
        val blocked = read(json(renderToken = "", blocked = "needsUpdate"))
        assertTrue(blocked is SnapshotRead.Valid && blocked.snapshot.needsUpdate)
        assertRefused(json(renderToken = token, blocked = "needsUpdate"), "token on a blocked snapshot")
        assertRefused(json().replace("\"renderToken\":null", "\"renderToken\":null,\"blocked\":null"), "null blocked")
    }

    @Test
    fun strictJsonRefusesWhatTheContractDoesNotUse() {
        for (bad in listOf("{\"a\":1,}", "{'a':1}", "{\"a\":01}", "{\"a\":12345678901234567}", "{\"a\":\"\\x\"}", "nul", "{\"a\":1}{")) {
            try {
                StrictJson.parse(bad)
                fail("accepted $bad")
            } catch (e: StrictJson.Malformed) {
                // expected
            }
        }
        val deep = "[".repeat(StrictJson.MAX_DEPTH + 2) + "]".repeat(StrictJson.MAX_DEPTH + 2)
        try {
            StrictJson.parse(deep)
            fail("accepted deep nesting")
        } catch (e: StrictJson.Malformed) {
            // expected
        }
        assertEquals(mapOf("a" to listOf(1L, -2L, "é\n", true, null)), StrictJson.parse("{\"a\":[1,-2,\"\\u00e9\\n\",true,null]}"))
    }
}
