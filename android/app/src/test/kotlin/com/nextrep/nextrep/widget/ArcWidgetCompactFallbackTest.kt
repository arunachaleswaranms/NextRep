package com.nextrep.nextrep.widget

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Phase 13E2 compact closure (docs/PHASE_13E2.md § 33): the final compact
 * fallback of [ArcWidgetSizing] where no style holds a state's essentials
 * at the device's text scale.
 *
 * Text is measured with Roboto's advance widths ([RobotoMetrics], the
 * same fonts the API 26 and API 36 emulators draw with), linearly and with
 * Android 14+'s non-linear 2×. The emulator runs of § 33 check the same
 * renders as real RemoteViews.
 */
class ArcWidgetCompactFallbackTest {
    private val states = SizingStates.all

    /** Every size the qualification measured or modelled, in dp. */
    private val realSizes = linkedMapOf(
        "pixel 2x1" to (165f to 94.9f),
        "pixel 4x1" to (346f to 94.9f),
        "pixel 2x2" to (165f to 214f),
        "pixel 4x2" to (346f to 214f),
        "larger 2x1 (API 36 measured)" to (142f to 81f),
        "larger 2x1 (model)" to (142f to 80f),
        "larger 4x1 (model)" to (296f to 80f),
        "larger 4x1 (API 36 measured)" to (300f to 81f),
        "larger 2x2 (API 36 measured)" to (142f to 178f),
        "larger 2x2 (model)" to (142f to 182f),
        "larger 4x2 (model)" to (296f to 182f),
        "API 26 2x1" to (134.5f to 114f),
        "API 26 2x1 (113)" to (134.5f to 113f),
        "API 26 2x2" to (134.5f to 244f),
        "API 24 4x2" to (291f to 225f),
    )

    /** The provider's declared minimum: no launcher produced it (§ 32.1), kept as the floor. */
    private val declaredMinimum = 110f to 40f

    private val metrics = listOf(1f, 1.15f, 1.3f, 1.5f, 2f).map { "$it" to RobotoMetrics(it) } +
        ("2 non-linear" to RobotoMetrics.nonLinear2x())

    /** The three cells § 32.1 left incomplete. */
    private val larger2x1 = 142f to 81f
    private val larger4x1 = 296f to 80f
    private val api26TwoByOne = 134.5f to 114f
    private val twoX = RobotoMetrics.nonLinear2x()
    private val twoXLinear = RobotoMetrics(2f)

    private fun fit(state: String, size: Pair<Float, Float>, m: TextMetrics) =
        ArcWidgetSizing.fit(states.getValue(state), size.first, size.second, m)

    /** The rows a reader sees, top to bottom, as the renderer draws them. */
    private fun rows(f: ArcFit): List<String> = listOfNotNull(
        f.title.takeIf { f.showTitle },
        f.detail?.takeIf { f.showDetail }?.let { if (f.dateInline) it + ArcWidgetSizing.INLINE_SEPARATOR + f.date else it },
        f.date.takeIf { f.showDate && !f.dateInline },
    )

    private val counted = listOf("active", "minimumDay", "perfectDay", "pauseScheduled", "busyBadges", "noHabits")
    private val countPattern = Regex("\\d+ ?(/|of) ?\\d+ habits")

    @Test
    fun noStateIsEverABlankCardAtAnySizeOrScale() {
        for ((scale, m) in metrics) {
            for ((name, size) in realSizes + ("declared minimum" to declaredMinimum)) {
                for (state in states.keys) {
                    val f = fit(state, size, m)
                    assertTrue("$state $name at $scale is blank", rows(f).isNotEmpty())
                }
            }
        }
    }

    @Test
    fun noRealSizeShowsOnlyADateWhereAStateLabelExists() {
        for ((scale, m) in metrics) {
            for ((name, size) in realSizes) {
                for (state in states.keys) {
                    val f = fit(state, size, m)
                    assertTrue("$state $name at $scale shows only ${rows(f)}", f.showTitle || f.showDetail)
                }
            }
        }
    }

    @Test
    fun theLargerTwoByOneAtTwoTimesTextShowsEachStatesLabelAndDate() {
        // 142 × 81 dp holds two rows of 12 sp text at 200 % (24 dp, 28.5 dp
        // a line, 73 dp inside the padding), each about 127 dp wide.
        val expected = mapOf(
            "paused" to listOf("Paused", "Tue 8 Dec"),
            "setup" to listOf("Not started", "Tue 8 Dec"),
            "noArc" to listOf("No Arc yet", "Tue 8 Dec"),
            "completed" to listOf("Completed", "Tue 8 Dec"),
            "ended" to listOf("Ended early", "Tue 8 Dec"),
            "notStarted" to listOf("Not started", "Tue 8 Dec"),
            // The label says the date isn't today's.
            "stale" to listOf("Out of date", "23 Dec"),
            "needsUpdate" to listOf("Open app to update"),
            "unavailable" to listOf("Open NextRep"),
            "notParticipating" to listOf("Day 18/92", "Tue 8 Dec"),
        )
        for (m in listOf(twoX, twoXLinear)) {
            for (size in listOf(larger2x1, 142f to 80f)) {
                for ((state, shown) in expected) {
                    val f = fit(state, size, m)
                    assertEquals("$state $size", shown, rows(f))
                    assertTrue("$state complete", f.complete)
                }
            }
        }
    }

    @Test
    fun theLargerTwoByOneCannotHoldTheCountsBesideTheDayAndTheDateMeasured() {
        // The one documented exception (owner decision E2-G2): for counted
        // states three essentials need three rows or a row of
        // "4/6 habits · 8 Dec", and neither fits. Measured, not assumed.
        val inner = larger2x1.first - 2 * ArcWidgetSizing.TIGHT_PADDING_H_DP
        val room = larger2x1.second - 2 * ArcWidgetSizing.COMPACT_PADDING_V_DP
        for (m in listOf(twoX, twoXLinear)) {
            val sp = ArcWidgetSizing.SMALL_SP
            assertTrue("three rows don't fit", 3 * m.lineStep(sp) > room)
            assertTrue("two rows fit", 2 * m.lineStep(sp) <= room)
            assertTrue("each row alone fits", m.width("Day 18/92", sp, true) * 1.02f <= inner && m.width("4/6 habits", sp, false) * 1.02f <= inner)
            assertTrue("counts and date don't share a line", m.width("4/6 habits · 8 Dec", sp, false) > inner)
            assertTrue("day and date don't share a line", m.width("Day 18/92 · 8 Dec", sp, true) > inner)
            assertTrue("day and counts don't share a line", m.width("Day 18/92 · 4/6 habits", sp, true) > inner)
            for (state in counted) {
                val f = fit(state, larger2x1, m)
                assertFalse("$state is recorded as incomplete", f.complete)
                assertEquals(state, listOf("Day 18/92", "Tue 8 Dec"), rows(f))
            }
            // Uncertain: the action and the date, never a count.
            val uncertain = fit("uncertain", larger2x1, m)
            assertFalse(uncertain.complete)
            assertEquals(listOf("Open app", "Tue 8 Dec"), rows(uncertain))
        }
    }

    @Test
    fun theLargerFourByOneKeepsEveryCountBesideTheDate() {
        for (m in listOf(twoX, twoXLinear)) {
            for (state in counted + "uncertain") for (size in listOf(larger4x1, 300f to 81f)) {
                val f = fit(state, size, m)
                val content = states.getValue(state)
                assertTrue("$state ${rows(f)}", f.complete)
                assertTrue(f.dateInline)
                assertEquals("Day 18 of 92", f.title)
                assertEquals(content.detailShort + " · Tue 8 Dec", rows(f)[1])
            }
            assertEquals(listOf("Day 18 of 92", "4/6 habits · Tue 8 Dec"), rows(fit("active", larger4x1, m)))
            assertEquals(listOf("Day 18 of 92", "Open app · Tue 8 Dec"), rows(fit("uncertain", larger4x1, m)))
        }
    }

    @Test
    fun theApi26TwoByOneAtTwoTimesTextIsCompleteInEveryState() {
        for (m in listOf(twoXLinear, twoX)) {
            for (size in listOf(api26TwoByOne, 134.5f to 113f)) {
                for ((state, content) in states) {
                    val f = fit(state, size, m)
                    assertTrue("$state $size ${rows(f)}", f.complete)
                    assertTrue(f.showTitle)
                    assertEquals(content.dateLabel != null, f.showDate)
                }
            }
            // The full wording where it wraps into the room 6 dp side padding leaves.
            assertEquals(listOf("Your setup is saved", "Tue 8 Dec"), rows(fit("setup", api26TwoByOne, m)))
            assertEquals(listOf("Winter Arc complete", "Tue 8 Dec"), rows(fit("completed", api26TwoByOne, m)))
            assertEquals(listOf("Start your Winter Arc", "Tue 8 Dec"), rows(fit("noArc", api26TwoByOne, m)))
            assertEquals(listOf("Paused", "Tue 8 Dec"), rows(fit("paused", api26TwoByOne, m)))
            assertEquals(listOf("Ended early", "Tue 8 Dec"), rows(fit("ended", api26TwoByOne, m)))
            assertEquals(listOf("Out of date", "Updated 23 Dec"), rows(fit("stale", api26TwoByOne, m)))
            assertEquals(listOf("Day 18/92", "4/6 habits", "Tue 8 Dec"), rows(fit("active", api26TwoByOne, m)))
        }
    }

    @Test
    fun countsAreShownWhereverTheSizeHoldsThem() {
        // Every real size but the larger 2 × 1 at 200 % shows today's counts.
        for ((scale, m) in metrics) {
            for ((name, size) in realSizes) {
                val exception = size.first == 142f && size.second <= 81f && scale.startsWith("2")
                for (state in counted) {
                    val f = fit(state, size, m)
                    if (exception) continue
                    assertTrue("$state $name at $scale: ${rows(f)}", f.complete && f.showDetail)
                    val content = states.getValue(state)
                    if ((content.habitsTotal ?: 0) > 0) assertTrue("$state $name $scale: ${f.detail}", countPattern.containsMatchIn(f.detail!!))
                }
            }
        }
    }

    @Test
    fun staleAndUncertainNeverShowACountAndAlwaysSayWhy() {
        for ((scale, m) in metrics) {
            for ((name, size) in realSizes + ("declared minimum" to declaredMinimum)) {
                for (state in listOf("stale", "uncertain")) {
                    val f = fit(state, size, m)
                    val label = "$state $name at $scale: ${rows(f)}"
                    assertFalse(label, rows(f).any { countPattern.containsMatchIn(it) })
                    assertFalse(label, f.showHabitsBar || f.showBadge)
                    if (name == "declared minimum") continue
                    assertTrue(label, f.showDate)
                }
                val stale = fit("stale", size, m)
                // A stale date never stands alone: it says "updated", or the
                // label above it says the widget is out of date.
                if (stale.showDate) {
                    assertTrue(
                        "stale $name $scale: ${rows(stale)}",
                        stale.date!!.contains("pdated") || (stale.showTitle && stale.title == ArcWidgetPresenter.OUT_OF_DATE),
                    )
                }
                if (name != "declared minimum") {
                    assertTrue(stale.showTitle && stale.title in setOf(ArcWidgetPresenter.OPEN_TO_UPDATE, ArcWidgetPresenter.OUT_OF_DATE))
                }
                val uncertain = fit("uncertain", size, m)
                if (name != "declared minimum") {
                    // The update action is shown, as the title where the day doesn't fit beside it.
                    val action = setOf(ArcWidgetPresenter.OPEN_TO_UPDATE, ArcWidgetPresenter.OPEN_APP_TO_UPDATE, ArcWidgetPresenter.OPEN_APP)
                    assertTrue("uncertain $name $scale: ${rows(uncertain)}", rows(uncertain).any { r -> action.any { r.startsWith(it) } })
                }
            }
        }
    }

    @Test
    fun needsUpdateAndUnavailableAlwaysShowAnAction() {
        val actions = setOf(
            ArcWidgetPresenter.NEEDS_UPDATE,
            ArcWidgetPresenter.OPEN_APP_TO_FINISH,
            ArcWidgetPresenter.OPEN_APP_TO_UPDATE,
            ArcWidgetPresenter.OPEN,
            ArcWidgetPresenter.OPEN_APP,
        )
        for ((scale, m) in metrics) {
            for ((name, size) in realSizes) {
                for (state in listOf("needsUpdate", "unavailable")) {
                    val f = fit(state, size, m)
                    assertTrue("$state $name $scale", f.complete && f.showTitle && f.title in actions)
                }
            }
            // Below every real placement, at least the word "Open".
            for (state in listOf("needsUpdate", "unavailable")) {
                assertTrue(fit(state, declaredMinimum, m).showTitle)
            }
        }
    }

    @Test
    fun theSpokenSummaryKeepsTheFullWordingInTheFallback() {
        for (m in listOf(twoX, twoXLinear)) {
            for (size in listOf(larger2x1, larger4x1, api26TwoByOne, declaredMinimum)) {
                for ((state, content) in states) {
                    val f = fit(state, size, m)
                    val spoken = ArcWidgetPresenter.spoken(content, f)
                    assertTrue("$state: $spoken", spoken.contains(content.title))
                    content.dateLabel?.let { assertTrue("$state: $spoken", spoken.contains(it)) }
                    content.detail?.let { assertTrue("$state: $spoken", spoken.contains(it)) }
                }
            }
        }
        assertEquals(
            "NextRep. Tue 8 Dec. Day 18 of 92. 4 of 6 habits today.",
            ArcWidgetPresenter.spoken(states.getValue("active"), fit("active", larger2x1, twoX)),
        )
        assertEquals(
            "NextRep. Last updated Wed 23 Dec. Open NextRep to update.",
            ArcWidgetPresenter.spoken(states.getValue("stale"), fit("stale", larger2x1, twoX)),
        )
        assertEquals(
            "NextRep. Open NextRep to finish updating.",
            ArcWidgetPresenter.spoken(states.getValue("needsUpdate"), fit("needsUpdate", larger2x1, twoX)),
        )
    }

    @Test
    fun theFallbackNeverReplacesAFitThatWasComplete() {
        // The default display at every scale and the two-row cells of a
        // larger display at 200 %: the styles above the fallback, as before.
        val roomy = listOf("pixel 2x1", "pixel 4x1", "pixel 2x2", "pixel 4x2", "larger 2x2 (model)", "larger 4x2 (model)", "API 26 2x2", "API 24 4x2")
        for ((scale, m) in metrics) {
            for (name in roomy) {
                for (state in states.keys) {
                    val f = fit(state, realSizes.getValue(name), m)
                    assertFalse("$state $name $scale took the fallback", f.style.tight)
                    assertTrue("$state $name $scale", f.complete)
                }
            }
        }
    }

    @Test
    fun theFallbackDrawsNoDecorationAtTwelveSpAndTheUsersScale() {
        for ((scale, m) in metrics) {
            for ((name, size) in realSizes + ("declared minimum" to declaredMinimum)) {
                for (state in states.keys) {
                    val f = fit(state, size, m)
                    if (!f.style.tight) continue
                    val label = "$state $name $scale"
                    assertFalse(label, f.showMark || f.showWordmark || f.showArcBar || f.showArcRow || f.showHabitsBar || f.showBadge)
                    assertEquals(label, ArcWidgetSizing.SMALL_SP, f.titleSp)
                    assertEquals(label, ArcWidgetSizing.SMALL_SP, f.detailSp)
                    assertTrue(label, f.style.compact)
                }
            }
        }
    }

    /** Greedy wrapping at spaces, written again independently of the sizing code. */
    private fun wrap(m: TextMetrics, text: String, bold: Boolean, width: Float): List<String>? {
        val out = mutableListOf<String>()
        for (word in text.split(' ')) {
            if (m.width(word, 12f, bold) * 1.02f > width) return null
            val last = out.lastOrNull()
            if (last != null && m.width("$last $word", 12f, bold) * 1.02f <= width) out[out.size - 1] = "$last $word" else out += word
        }
        return out
    }

    @Test
    fun everyFallbackRowFitsWholeWithNoClippingOrEllipsis() {
        for ((scale, m) in metrics) {
            for ((name, size) in realSizes + ("declared minimum" to declaredMinimum)) {
                for (state in states.keys) {
                    val f = fit(state, size, m)
                    if (!f.style.tight) continue
                    val label = "$state $name $scale: ${rows(f)}"
                    val inner = size.first - 2 * ArcWidgetSizing.TIGHT_PADDING_H_DP
                    val room = size.second - 2 * ArcWidgetSizing.COMPACT_PADDING_V_DP
                    var lines = 0
                    if (f.showTitle) {
                        val wrapped = wrap(m, f.title, true, inner)
                        assertNotNull(label, wrapped)
                        assertEquals(label, wrapped!!.size, f.titleLines)
                        lines += wrapped.size
                    }
                    if (f.showDetail) {
                        if (f.dateInline) {
                            assertTrue(label, m.width(rows(f)[if (f.showTitle) 1 else 0], 12f, false) * 1.02f <= inner)
                            assertEquals(label, 1, f.detailLines)
                            lines += 1
                        } else {
                            val wrapped = wrap(m, f.detail!!, false, inner)
                            assertNotNull(label, wrapped)
                            assertEquals(label, wrapped!!.size, f.detailLines)
                            lines += wrapped.size
                        }
                    }
                    if (f.showDate && !f.dateInline) {
                        val wrapped = wrap(m, f.date!!, false, inner)
                        assertNotNull(label, wrapped)
                        assertEquals(label, wrapped!!.size, f.dateLines)
                        lines += wrapped.size
                    }
                    assertTrue(label, lines * m.lineStep(12f) <= room)
                }
            }
        }
    }

    @Test
    fun theFallbackLabelsSayTheSameStateInFewerWords() {
        val labels = mapOf(
            "paused" to listOf("Paused"),
            "setup" to listOf("Setup saved", "Not started"),
            "noArc" to listOf("No Arc yet", "No Arc"),
            "completed" to listOf("Arc complete", "Completed"),
            "ended" to listOf("Ended early", "Ended"),
            "notStarted" to listOf("Not started"),
            "stale" to listOf("Out of date", "Open app", "Open"),
            "needsUpdate" to listOf("Open app to update", "Open app", "Open"),
            "unavailable" to listOf("Open app", "Open"),
        )
        for ((state, words) in labels) {
            val fallbacks = states.getValue(state).fallbacks
            assertEquals(state, words, fallbacks.mapNotNull { it.title }.distinct())
        }
        // Counted states fall back to the day and the date, never a count
        // and never as complete.
        for (state in counted) {
            val fallbacks = states.getValue(state).fallbacks
            assertTrue(fallbacks.none { it.keepsEssentials })
            assertTrue(fallbacks.mapNotNull { it.title }.all { it == "Day 18/92" })
        }
        // A day is never shown without its date; a stale date never without its label.
        for ((state, content) in states) {
            for (fb in content.fallbacks) {
                if (fb.title?.startsWith("Day ") == true) assertNotNull(state, fb.date)
                if (state == "stale" && fb.date != null) assertEquals(ArcWidgetPresenter.OUT_OF_DATE, fb.title)
            }
        }
    }
}
