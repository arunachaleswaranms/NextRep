package com.nextrep.nextrep.widget

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.time.LocalDate

/**
 * Phase 13E2: the parser accepts exactly what Dart's builder writes. The
 * files are written by test/features/arc_widget/arc_widget_snapshot_parity_test.dart
 * (UPDATE_WIDGET_FIXTURES=1), which also checks they are still current.
 */
class ArcSnapshotContractTest {
    private fun fixture(name: String): ByteArray {
        // Gradle runs unit tests from android/app.
        val file = listOf("../../test/fixtures/widget", "test/fixtures/widget")
            .map { File(it, "$name.json") }
            .first { it.isFile }
        return file.readBytes()
    }

    private fun valid(name: String): ArcSnapshot {
        val read = ArcSnapshotParser.parse(fixture(name))
        assertTrue("$name: $read", read is SnapshotRead.Valid)
        return (read as SnapshotRead.Valid).snapshot
    }

    private val generated = LocalDate.of(2026, 12, 8)

    @Test
    fun activeFixtureParsesAndPresents() {
        val s = valid("active")
        assertEquals(ArcSnapshot.Home.ACTIVE, s.home)
        assertEquals(7, s.days.size)
        val c = ArcWidgetPresenter.present(SnapshotRead.Valid(s), MarkerState.ABSENT, generated)
        assertEquals(ArcWidgetState.ACTIVE, c.state)
        assertEquals("Day 1 of 92", c.title)
        assertEquals("1 of 4 habits today", c.detail)
        assertEquals("Minimum Day", c.badge)
        assertEquals("Day 2 of 92", ArcWidgetPresenter.present(SnapshotRead.Valid(s), MarkerState.ABSENT, generated.plusDays(1)).title)
    }

    @Test
    fun noneAndSetupFixtures() {
        assertEquals(ArcSnapshot.Home.NONE, valid("none").home)
        assertNull(valid("none").sessionId)
        assertEquals(ArcSnapshot.Home.SETUP, valid("setup").home)
    }

    @Test
    fun completedFixture() {
        val s = valid("completed")
        assertEquals(ArcSnapshot.Home.COMPLETED, s.home)
        val c = ArcWidgetPresenter.present(SnapshotRead.Valid(s), MarkerState.ABSENT, s.generatedOn)
        assertEquals(ArcWidgetState.COMPLETED, c.state)
        assertEquals("Winter Arc complete", c.title)
        assertEquals(100, c.arcPercent)
    }
}
