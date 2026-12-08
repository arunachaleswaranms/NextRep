package com.nextrep.nextrep.widget

import com.nextrep.nextrep.widget.SnapshotFixture.DaySpec
import com.nextrep.nextrep.widget.SnapshotFixture.GENERATED
import com.nextrep.nextrep.widget.SnapshotFixture.activeDays
import com.nextrep.nextrep.widget.SnapshotFixture.json
import java.time.LocalDate

/** Every widget state of spec § 4.3, as the presenter makes it from synthetic snapshots, for the sizing tests. */
internal object SizingStates {
    private fun present(text: String, today: LocalDate = GENERATED, marker: MarkerState = MarkerState.ABSENT) =
        ArcWidgetPresenter.present(ArcSnapshotParser.parse(text.toByteArray()), marker, today)

    private fun first(spec: DaySpec) = activeDays().mapIndexed { i, (d, s) -> d to if (i == 0) spec else s }

    /** A Wednesday the 23rd: the widest stale date, "Last updated Wed 23 Dec". */
    private val WIDE_DATE: LocalDate = LocalDate.of(2026, 12, 23)

    val all: Map<String, ArcWidgetContent> = linkedMapOf(
        "active" to present(json()),
        "minimumDay" to present(json(days = first(DaySpec(minimumDay = true)))),
        "perfectDay" to present(json(days = first(DaySpec(perfect = true, done = 6)))),
        "pauseScheduled" to present(json(days = first(DaySpec(pauseScheduled = true)))),
        "busyBadges" to present(json(days = first(DaySpec(perfect = true, done = 6, minimumDay = true, pauseScheduled = true)))),
        "noHabits" to present(json(days = first(DaySpec(done = 0, total = 0)))),
        "paused" to present(json(days = first(DaySpec(state = "paused", title = "Paused after Day 18 of 92", counts = false)))),
        "stale" to present(json(generated = WIDE_DATE, days = activeDays(WIDE_DATE)), today = WIDE_DATE.plusDays(7)),
        "uncertain" to present(json(), marker = MarkerState.PRESENT),
        "unavailable" to ArcWidgetPresenter.present(SnapshotRead.Missing, MarkerState.ABSENT, GENERATED),
        "needsUpdate" to present(json(renderToken = "", blocked = "needsUpdate")),
        "setup" to present(json(home = "setup", sessionId = null)),
        "noArc" to present(json(home = "none", sessionId = null)),
        "completed" to present(
            json(home = "completed", days = first(DaySpec(state = "finished", title = "Winter Arc complete", dayNumber = 92, counts = false))),
        ),
        "ended" to present(
            json(home = "ended", days = first(DaySpec(state = "ended", title = "Ended early · Day 40 of 92", dayNumber = 40, counts = false))),
        ),
        "notStarted" to present(json(days = first(DaySpec(state = "notStarted", title = "Starts in 3 days", dayNumber = 0, counts = false)))),
        "notParticipating" to present(json(days = first(DaySpec(counts = false)))),
    )
}
