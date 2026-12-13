package com.nextrep.nextrep.widget

import com.nextrep.nextrep.widget.SnapshotFixture.DaySpec
import com.nextrep.nextrep.widget.SnapshotFixture.GENERATED
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate

/**
 * Phase 13E3: what the Quick Hydration widget shows and when it offers
 * "+1 glass" (ANDROID_WIDGET_SPEC § 6.1, § 6.2, § 6.6, § 6.8; prompt § 7–10).
 */
class QuickHydrationPresenterTest {
    private val token = "AbCdEfGhIjKlMnOpQrSt-_"
    private val nb = ' '

    private fun read(json: String) = ArcSnapshotParser.parse(json.toByteArray())

    private fun snapshot(
        value: Int = 3,
        target: Int = 8,
        renderToken: String? = token,
        home: String = "active",
        generated: LocalDate = GENERATED,
        days: List<Pair<LocalDate, DaySpec>> = SnapshotFixture.activeDays(generated),
        stamp: Long? = 1_765_180_800,
        minimumDay: Boolean = false,
        blocked: String? = null,
    ): String {
        var json = SnapshotFixture.json(
            home = home,
            generated = generated,
            days = days.mapIndexed { i, (d, s) -> d to if (i == 0) s.copy(minimumDay = minimumDay) else s },
            renderToken = renderToken,
            blocked = blocked,
            waterValue = value,
        )
        json = json.replaceFirst(
            "\"value\":$value,\"target\":8,\"unit\":\"glasses\",\"reached\":${value >= 8}",
            "\"value\":$value,\"target\":$target,\"unit\":\"glasses\",\"reached\":${value >= target}",
        )
        if (stamp == null) json = json.replaceFirst("\"stamp\":1765180800", "\"stamp\":null")
        return json
    }

    private fun present(
        json: String = snapshot(),
        marker: MarkerState = MarkerState.ABSENT,
        today: LocalDate = GENERATED,
        notice: WaterNotice? = null,
        logging: Boolean = false,
    ) = QuickHydrationPresenter.present(read(json), marker, today, notice, logging)

    @Test
    fun todaysWaterBelowTargetOffersOneGlassWithTheRendersVersionAndToken() {
        val content = present()
        assertEquals(WaterWidgetState.ACTIVE, content.state)
        assertEquals(listOf("3$nb/${nb}8 glasses", "3$nb/${nb}8"), content.status)
        assertEquals("Tue 8 Dec", content.date)
        assertEquals("8 Dec", content.dateShort)
        assertEquals(3, content.value)
        assertEquals(8, content.target)
        val action = content.action!!
        assertEquals(WaterAction(7, GENERATED, 3, 1_765_180_800, token, "Log one glass of water, 3 of 8 today"), action)
        assertEquals(WidgetCommand(41, 7, GENERATED, 3, 1_765_180_800, token), action.command(41))
        assertEquals("NextRep Water. Tue 8 Dec. 3 of 8 glasses today.", content.description)
    }

    @Test
    fun theStatusReadsAsTheSpecWritesIt() {
        // Non-breaking spaces keep the count together; they read the same.
        fun plain(s: String) = s.replace(nb, ' ')
        assertEquals("8 / 8 · Goal reached", plain(present(snapshot(value = 8)).status.single()))
        assertEquals("3 / 3 · Goal reached · Minimum Day", plain(present(snapshot(value = 3, target = 3, minimumDay = true)).status.first()))
        assertEquals("1 / 3 glasses · Minimum Day", plain(present(snapshot(value = 1, target = 3, minimumDay = true)).status.first()))
        assertEquals("1 / 3 · Minimum Day", plain(present(snapshot(value = 1, target = 3, minimumDay = true)).status.last()))
    }

    @Test
    fun theExactApprovedWording() {
        assertEquals("Water isn't in today's habits", QuickHydrationPresenter.WATER_OFF)
        assertEquals("Open NextRep to check today's Water", QuickHydrationPresenter.UNCERTAIN)
        assertEquals("Glass logged · Open NextRep to refresh", QuickHydrationPresenter.LOGGED_NOT_REFRESHED)
        assertEquals("Couldn't log a glass · Open NextRep", QuickHydrationPresenter.FAILED)
        assertEquals("Open NextRep to finish updating", QuickHydrationPresenter.NEEDS_UPDATE)
        assertEquals("+1 glass", QuickHydrationPresenter.BUTTON)
        assertEquals("Water", QuickHydrationPresenter.LABEL)
    }

    @Test
    fun minimumDayIsTheEffectiveTargetAndCapsTheButton() {
        val below = present(snapshot(value = 1, target = 3, minimumDay = true))
        assertEquals(WaterWidgetState.MINIMUM_DAY, below.state)
        assertEquals("Log one glass of water, 1 of 3 today", below.action!!.description)
        assertEquals("NextRep Water. Tue 8 Dec. 1 of 3 glasses today. Minimum Day.", below.description)
        val at = present(snapshot(value = 3, target = 3, minimumDay = true))
        assertEquals(WaterWidgetState.GOAL_REACHED, at.state)
        assertNull(at.action)
    }

    @Test
    fun goalReachedOffersNoButton() {
        for (value in listOf(8, 9)) {
            val content = present(snapshot(value = value))
            assertEquals(WaterWidgetState.GOAL_REACHED, content.state)
            assertNull(content.action)
            assertEquals("NextRep Water. Tue 8 Dec. $value of 8 glasses today. Goal reached.", content.description)
        }
    }

    @Test
    fun everyMissingConditionHidesTheButton() {
        val cases = mapOf(
            "generated yesterday (display only)" to present(snapshot(generated = GENERATED.minusDays(1))),
            "no stamp" to present(snapshot(stamp = null)),
            "no token" to present(snapshot(renderToken = null)),
            "withdrawn" to present(snapshot(renderToken = "", blocked = "needsUpdate")),
            "marker" to present(marker = MarkerState.PRESENT),
            "unknown marker" to present(marker = MarkerState.UNKNOWN),
            "goal" to present(snapshot(value = 8)),
            "logging" to present(logging = true),
            "failed notice" to present(notice = WaterNotice.FAILED),
            "logged notice" to present(notice = WaterNotice.LOGGED_NOT_REFRESHED),
            "no snapshot" to QuickHydrationPresenter.present(SnapshotRead.Missing, MarkerState.ABSENT, GENERATED, null, false),
            "invalid" to present("{"),
            "tomorrow" to present(today = GENERATED.plusDays(1)),
            "yesterday" to present(today = GENERATED.minusDays(1)),
            "past the horizon" to present(today = GENERATED.plusDays(7)),
        )
        for ((case, content) in cases) assertNull(case, content.action)
        assertEquals(WaterWidgetState.DISPLAY_ONLY, cases.getValue("generated yesterday (display only)").state)
    }

    @Test
    fun theStatesSayWhatTheSpecSays() {
        assertEquals(WaterWidgetState.UNCERTAIN, present(marker = MarkerState.PRESENT).state)
        assertEquals(QuickHydrationPresenter.UNCERTAIN, present(marker = MarkerState.PRESENT).status.single())
        assertEquals("Tue 8 Dec", present(marker = MarkerState.PRESENT).date)
        assertNull("no count while uncertain", present(marker = MarkerState.PRESENT).value)
        assertEquals(QuickHydrationPresenter.FAILED, present(notice = WaterNotice.FAILED).status.single())
        assertEquals(QuickHydrationPresenter.LOGGED_NOT_REFRESHED, present(notice = WaterNotice.LOGGED_NOT_REFRESHED).status.single())
        assertNull(present(notice = WaterNotice.LOGGED_NOT_REFRESHED).value)
        assertEquals("Logging…", present(logging = true).status.single())
        assertNull("no optimistic count", present(logging = true).value)
        val withdrawn = present(snapshot(renderToken = "", blocked = "needsUpdate"))
        assertEquals(WaterWidgetState.NEEDS_UPDATE, withdrawn.state)
        assertEquals(QuickHydrationPresenter.NEEDS_UPDATE, withdrawn.status.single())
        val stale = present(today = GENERATED.plusDays(7))
        assertEquals(WaterWidgetState.STALE, stale.state)
        assertEquals("Updated 8 Dec", stale.date)
        assertEquals(WaterWidgetState.UNAVAILABLE, present("{").state)
    }

    @Test
    fun precedenceNeedsUpdateThenLoggingThenLoggedThenMarkerThenFailed() {
        val withdrawn = snapshot(renderToken = "", blocked = "needsUpdate")
        assertEquals(WaterWidgetState.NEEDS_UPDATE, present(withdrawn, MarkerState.PRESENT, logging = true).state)
        assertEquals(WaterWidgetState.LOGGING, present(marker = MarkerState.PRESENT, notice = WaterNotice.FAILED, logging = true).state)
        assertEquals(
            WaterWidgetState.LOGGED_NOT_REFRESHED,
            present(marker = MarkerState.PRESENT, notice = WaterNotice.LOGGED_NOT_REFRESHED).state,
        )
        assertEquals(WaterWidgetState.UNCERTAIN, present(marker = MarkerState.PRESENT, notice = WaterNotice.FAILED).state)
        assertEquals(WaterWidgetState.FAILED, present(notice = WaterNotice.FAILED).state)
    }

    @Test
    fun aNoticeOfAnotherDayIsntShown() {
        // The snapshot is yesterday's (no publish since midnight): the
        // notice was about yesterday's command.
        val old = snapshot(generated = GENERATED.minusDays(1))
        assertEquals(WaterWidgetState.DISPLAY_ONLY, present(old, notice = WaterNotice.FAILED).state)
        assertEquals(WaterWidgetState.DISPLAY_ONLY, present(old, notice = WaterNotice.LOGGED_NOT_REFRESHED).state)
    }

    @Test
    fun lifecycleStatesHaveNoButtonAndNoCount() {
        // Today's entry replaced; the other six dates of the horizon kept.
        fun today(spec: DaySpec) = listOf(GENERATED to spec) + SnapshotFixture.activeDays().drop(1)
        val paused = today(DaySpec(state = "paused", title = "Paused after Day 18 of 92", counts = false))
        val notStarted = today(DaySpec(state = "notStarted", title = "Starts Thu 10 Dec", dayNumber = 0, counts = false))
        val finished = today(DaySpec(state = "finished", title = "Arc complete", counts = false))
        val ended = today(DaySpec(state = "ended", title = "Ended early", counts = false))
        val notParticipating = today(DaySpec(counts = false))
        val waterOff = today(DaySpec(water = false))
        val expected = listOf(
            snapshot(days = paused) to WaterWidgetState.PAUSED,
            snapshot(days = notStarted) to WaterWidgetState.NOT_STARTED,
            snapshot(days = finished, home = "completed") to WaterWidgetState.COMPLETED,
            snapshot(days = ended, home = "ended") to WaterWidgetState.ENDED,
            snapshot(days = notParticipating) to WaterWidgetState.NOT_PARTICIPATING,
            snapshot(days = waterOff) to WaterWidgetState.WATER_OFF,
            SnapshotFixture.json(home = "none", sessionId = null, renderToken = token) to WaterWidgetState.NO_ARC,
            SnapshotFixture.json(home = "setup", sessionId = null, renderToken = token) to WaterWidgetState.SETUP,
        )
        for ((json, state) in expected) {
            val content = present(json)
            assertEquals(json, state, content.state)
            assertNull(content.action)
            assertNull(content.value)
        }
        assertEquals("Water isn't in today's habits", present(snapshot(days = waterOff)).status.single())
        // A pause scheduled for tomorrow: today is still a challenge day.
        val scheduled = today(DaySpec(pauseScheduled = true))
        assertNotNull(present(snapshot(days = scheduled)).action)
    }

    @Test
    fun noPersonalTextReachesTheWidget() {
        val personal = SnapshotFixture.activeDays().mapIndexed { i, (d, s) -> d to s.copy(title = "Secret plan $i") }
        val contents = listOf(
            present(snapshot(days = personal)),
            present(snapshot(days = personal), marker = MarkerState.PRESENT),
            present(snapshot(days = personal, value = 8)),
        )
        for (content in contents) {
            val words = content.status + content.spokenStatus + content.description + (content.action?.description ?: "")
            assertTrue(words.none { "Secret" in it || token in it || "1765180800" in it })
        }
    }
}

/** Phase 13E3: the Quick Hydration widget fitted to real sizes at the user's text scale (prompt § 8). */
class WaterWidgetSizingTest {
    private val token = "AbCdEfGhIjKlMnOpQrSt-_"
    private fun content(json: String = SnapshotFixture.json(renderToken = token)) =
        QuickHydrationPresenter.present(ArcSnapshotParser.parse(json.toByteArray()), MarkerState.ABSENT, GENERATED, null, false)

    private val scales = listOf(1f, 1.3f, 1.5f, 2f)

    /**
     * Real placements 13E2 measured (docs/PHASE_13E2.md): API 36 2 × 1
     * 165 × 95 dp (294 × 60 in landscape), 4 × 1 346 × 95, 2 × 2 165 × 206;
     * display size Larger 2 × 1 142 × 81, 4 × 1 300 × 81; API 26 2 × 1
     * 134.5 × 114.
     */
    private val sizes = listOf(
        165f to 95f, 294f to 60f, 346f to 95f, 165f to 206f, 142f to 81f, 300f to 81f, 134.5f to 114f,
    )

    @Test
    fun aRoomyWideWidgetShowsEverythingWithItsDecoration() {
        val fit = WaterWidgetSizing.fit(content(), 346f, 95f, RobotoMetrics(1f))
        assertEquals(WaterLayout.WIDE, fit.layout)
        assertTrue(fit.complete)
        assertTrue(fit.showBar)
        assertTrue(fit.showButton)
        assertTrue(fit.style.showBar && fit.style.showMark)
        assertTrue(fit.dateInline)
        assertEquals("3 / 8 glasses", fit.status)
    }

    @Test
    fun decorationGoesBeforeTheWording() {
        for ((w, h) in sizes) for (scale in scales) {
            val fit = WaterWidgetSizing.fit(content(), w, h, RobotoMetrics(scale))
            if (!fit.complete) continue
            val i = WaterWidgetSizing.STYLES.indexOf(fit.style)
            // A tighter style is used only once the bar and the mark are gone.
            if (i >= 3) assertFalse(fit.style.showBar || fit.style.showMark)
        }
    }

    @Test
    fun theButtonIsNeverShrunkAndNeverDrawnWithoutTheEssentials() {
        for ((w, h) in sizes) for (scale in scales) {
            val m = RobotoMetrics(scale)
            val fit = WaterWidgetSizing.fit(content(), w, h, m)
            if (fit.showButton) {
                assertTrue("$w×$h @$scale", fit.complete)
                assertTrue(h - 2 * fit.style.paddingV >= WaterWidgetSizing.BUTTON_MIN_DP)
                assertTrue(WaterWidgetSizing.buttonWidth(m, fit.style.buttonSp) >= WaterWidgetSizing.BUTTON_MIN_DP)
                assertTrue(fit.date != null)
            } else {
                assertTrue("$w×$h @$scale: withheld, never silently", fit.actionWithheld)
            }
        }
    }

    @Test
    fun aHeightBelowTheTargetWithholdsTheActionRatherThanShrinkIt() {
        val fit = WaterWidgetSizing.fit(content(), 250f, 50f, RobotoMetrics(1f))
        assertFalse(fit.showButton)
        assertTrue(fit.actionWithheld)
    }

    @Test
    fun everySizeAndScaleShowsSomethingAndTheMessagesInFull() {
        val messages = listOf(
            QuickHydrationPresenter.UNCERTAIN,
            QuickHydrationPresenter.LOGGED_NOT_REFRESHED,
            QuickHydrationPresenter.FAILED,
            QuickHydrationPresenter.NEEDS_UPDATE,
            QuickHydrationPresenter.WATER_OFF,
        )
        for (message in messages) for ((w, h) in sizes) for (scale in listOf(1f, 1.3f)) {
            val c = WaterWidgetContent(WaterWidgetState.UNCERTAIN, listOf(message), message, "Tue 8 Dec", "8 Dec", "Tue 8 Dec")
            val fit = WaterWidgetSizing.fit(c, w, h, RobotoMetrics(scale))
            assertTrue(fit.status.isNotEmpty())
            if (scale == 1f) assertTrue("$message $w×$h @$scale", fit.complete)
        }
    }

    @Test
    fun theUsualTwoByOneStacksTheButtonUnderWaterAndTheCount() {
        val fit = WaterWidgetSizing.fit(content(), 165f, 95f, RobotoMetrics(1f))
        assertEquals(WaterLayout.NARROW, fit.layout)
        assertTrue(fit.showButton)
        assertTrue(fit.complete)
        assertTrue(fit.statusInline)
        // At 1.3× the stacked bottom row, with the bar's start margin counted
        // (13E3 review, F4), would squeeze the button: side by side instead,
        // still complete with "+1" (as on API 36's launcher at 165 × 104).
        val larger = WaterWidgetSizing.fit(content(), 165f, 95f, RobotoMetrics(1.3f))
        assertEquals(WaterLayout.WIDE, larger.layout)
        assertTrue(larger.showButton && larger.complete)
    }

    /** The measured table the qualification reports (prompt § 8): where "+1" is offered, by size and scale. */
    @Test
    fun printsTheMeasuredFitTable() {
        for ((w, h) in sizes) for (scale in scales) {
            val fit = WaterWidgetSizing.fit(content(), w, h, RobotoMetrics(scale))
            println(
                "fit ${w}x$h @$scale: ${fit.layout} style ${WaterWidgetSizing.STYLES.indexOf(fit.style)} " +
                    "button=${fit.showButton} withheld=${fit.actionWithheld} complete=${fit.complete} " +
                    "status='${fit.status}' inline=${fit.statusInline} date='${fit.date}' dateInline=${fit.dateInline} bar=${fit.showBar}",
            )
        }
    }

    private fun minimumDay(value: Int = 1, target: Int = 3) = content(
        SnapshotFixture.json(
            renderToken = token,
            waterValue = value,
            days = SnapshotFixture.activeDays().mapIndexed { i, (d, spec) -> if (i == 0) d to spec.copy(minimumDay = true) else d to spec },
        ).replaceFirst(
            "\"value\":$value,\"target\":8,\"unit\":\"glasses\",\"reached\":${value >= 8}",
            "\"value\":$value,\"target\":$target,\"unit\":\"glasses\",\"reached\":${value >= target}",
        ),
    )

    @Test
    fun f4_minimumDayNeverSplitsItsWordsAndTakesNoMoreLinesThanNeeded() {
        val words = Regex("""Minimum\u00A0Day""")
        for (content in listOf(minimumDay(), minimumDay(3, 3))) {
            assertTrue(content.status.all { words.containsMatchIn(it) || !it.contains("Minimum") })
            for ((w, h) in sizes) for (scale in scales) {
                val m = RobotoMetrics(scale)
                val fit = WaterWidgetSizing.fit(content, w, h, m)
                if (!fit.complete) continue
                // No other wording that fits here would take fewer lines.
                assertTrue("$w×$h @$scale ${fit.status}", fit.statusLines <= MAX_LINES)
            }
        }
        // API 36's 2 × 1 (165 × 95): before, "1 / 3 ·" / "Minimum" / "Day" on three
        // lines; now one line under "Water", the date beside "+1".
        val usual = WaterWidgetSizing.fit(minimumDay(), 165f, 95f, RobotoMetrics(1f))
        assertEquals(WaterLayout.NARROW, usual.layout)
        assertEquals("1\u00A0/\u00A03 · Minimum\u00A0Day", usual.status)
        assertEquals(1, usual.statusLines)
        assertTrue(usual.showButton && usual.complete && usual.dateInline)
        // The smaller 2 × 1 (142 × 81): unchanged, read only (no room for a
        // 48 dp "+1" beside the words), two lines, nothing cut.
        val small = WaterWidgetSizing.fit(minimumDay(), 142f, 81f, RobotoMetrics(1f))
        assertTrue(small.actionWithheld && small.complete)
        assertEquals(2, small.statusLines)
    }

    @Test
    fun f4_theStackedBottomRowNeverSqueezesTheButton() {
        // quick_hydration_widget_narrow.xml's bottom row: the date, the bar
        // (always laid out, invisible when not drawn, 8 dp start margin), then
        // the button (8 dp start margin). Everything but the bar's width is
        // fixed, so it must fit the inner width, or LinearLayout squeezes the
        // last child: the button. Seen on API 36 at 2 × 1 (165.09 × 104 dp,
        // Minimum Day, 1×): "+1 glass" was cut by 8 dp beside "Sat 12 Dec".
        val all = sizes + listOf(165.09091f to 104f, 300.72726f to 60.727272f, 150f to 100f, 180f to 110f)
        for (content in listOf(content(), minimumDay(), minimumDay(3, 3))) for ((w, h) in all) {
            for (scale in scales + listOf(1.15f, 1.8f)) {
                val m = RobotoMetrics(scale)
                val fit = WaterWidgetSizing.fit(content, w, h, m)
                if (fit.layout != WaterLayout.NARROW) continue
                val inner = w - 2 * fit.style.paddingH
                val date = if (fit.dateInline && fit.date != null) m.width(fit.date!!, fit.style.dateSp, false) * 1.02f else 0f
                val button = if (fit.showButton) {
                    WaterWidgetSizing.BUTTON_GAP_DP + WaterWidgetSizing.buttonWidth(m, fit.style.buttonSp)
                } else {
                    0f
                }
                assertTrue(
                    "$w×$h @$scale ${fit.date} ${fit.status}: ${date + WaterWidgetSizing.GAP_DP + button} > $inner",
                    date + WaterWidgetSizing.GAP_DP + button <= inner,
                )
            }
        }
        // That placement now keeps the full button with the short date.
        val fit = WaterWidgetSizing.fit(minimumDay(), 165.09091f, 104f, RobotoMetrics(1f))
        assertTrue(fit.showButton && fit.complete)
    }

    @Test
    fun f4_aFullerWordingIsKeptWhereItTakesNoMoreLines() {
        val fit = WaterWidgetSizing.fit(minimumDay(), 346f, 95f, RobotoMetrics(1f))
        assertEquals("1\u00A0/\u00A03 glasses · Minimum\u00A0Day", fit.status)
    }

    @Test
    fun f4_everyStateKeepsTheDateAndCountAndNeverAShrunkenButtonAtEveryScale() {
        val states = listOf(content(), minimumDay(), minimumDay(3, 3), content(SnapshotFixture.json(renderToken = token, waterValue = 8)))
        for (c in states) for ((w, h) in sizes) for (scale in scales) {
            val m = RobotoMetrics(scale)
            val fit = WaterWidgetSizing.fit(c, w, h, m)
            assertTrue(fit.status.isNotEmpty())
            assertTrue("$w×$h @$scale", fit.date != null)
            assertTrue(fit.status.contains("/"))
            if (fit.showButton) {
                assertTrue(fit.complete)
                assertTrue(h - 2 * fit.style.paddingV >= WaterWidgetSizing.BUTTON_MIN_DP)
            } else if (c.action != null) {
                assertTrue(fit.actionWithheld)
            }
        }
    }

    /** F4: the configuration-change re-render is render only, and the text is sized in dp at render. */
    @Test
    fun f4_theConfigurationRerenderOnlyRendersAndTheTextIsSizedInDp() {
        val dir = java.io.File("src/main/kotlin/com/nextrep/nextrep/widget")
        val rerender = java.io.File(dir, "ConfigurationRerender.kt").readText()
        val code = rerender.lines().filterNot { it.trimStart().startsWith("*") || it.trimStart().startsWith("//") }.joinToString("\n")
        for (forbidden in listOf("NextRepEngine", "coordinator", "WidgetJobs", "publish", "writeMarker", "deleteMarker", "invalidate", "requestPublish", "schedule", "postDelayed", "Timer")) {
            assertFalse(forbidden, code.contains(forbidden))
        }
        assertTrue(code.contains("ArcProgressRenderer.renderAll(app, \"configuration\")"))
        val views = java.io.File(dir, "QuickHydrationViews.kt").readText()
        assertFalse(views.contains("setTextViewTextSize(R.id.water_label, TypedValue.COMPLEX_UNIT_SP"))
        assertEquals(6, Regex("""setTextViewTextSize\([^)]*COMPLEX_UNIT_DIP, textDp\(""").findAll(views).count())
        assertFalse(Regex("""setTextViewTextSize\([^)]*COMPLEX_UNIT_SP""").containsMatchIn(views))
        // Arc Progress is unchanged: its text stays in sp (Option A, 13E2).
        val arc = java.io.File(dir, "ArcProgressRenderer.kt").readText()
        assertFalse(arc.contains("COMPLEX_UNIT_DIP"))
    }

    @Test
    fun f4_onlyAScaleDensityOrWeightChangeIsARenderKey() {
        val a = ConfigurationRerender.Key(1f, 420, 0)
        assertEquals(a, ConfigurationRerender.Key(1f, 420, 0))
        assertNotEquals(a, ConfigurationRerender.Key(1.3f, 420, 0))
        assertNotEquals(a, ConfigurationRerender.Key(1f, 480, 0))
        assertNotEquals(a, ConfigurationRerender.Key(1f, 420, 300))
    }

    private companion object {
        const val MAX_LINES = 3
    }

}
