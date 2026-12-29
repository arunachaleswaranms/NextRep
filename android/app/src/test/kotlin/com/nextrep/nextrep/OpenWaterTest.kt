package com.nextrep.nextrep

import android.content.Intent
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/** Phase 13I-B: "Open Water" is one request and one navigation, whatever Android does to the activity. */
class OpenWaterTest {
    private val fromWidget = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
    private val fromRecents = fromWidget or Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY

    @Test
    fun aTapThatCreatesTheActivityCounts() {
        assertTrue(OpenWater.launchedBy(OpenWater.ACTION, fromWidget, recreated = false))
        assertTrue(OpenWater.newIntentIs(OpenWater.ACTION, fromWidget))
    }

    @Test
    fun aRecreatedActivityNeverReplaysItsLaunchIntent() {
        // Rotation without configChanges, "Don't keep activities", process death.
        assertFalse(OpenWater.launchedBy(OpenWater.ACTION, fromWidget, recreated = true))
    }

    @Test
    fun recentsNeverReplaysATap() {
        assertFalse(OpenWater.launchedBy(OpenWater.ACTION, fromRecents, recreated = false))
        assertFalse(OpenWater.newIntentIs(OpenWater.ACTION, fromRecents))
    }

    @Test
    fun noOtherActionIsATap() {
        val others = listOf(
            null, "", Intent.ACTION_MAIN, Intent.ACTION_VIEW, "SELECT_NOTIFICATION",
            "com.nextrep.nextrep.action.OPEN_WATER ", "com.nextrep.nextrep.action.open_water",
            "com.nextrep.nextrep.widget.action.LOG_GLASS",
        )
        for (action in others) {
            assertFalse("$action", OpenWater.launchedBy(action, fromWidget, recreated = false))
            assertFalse("$action", OpenWater.newIntentIs(action, fromWidget))
        }
    }

    @Test
    fun aRequestIsTakenOnceAndRepeatedTapsAreOne() {
        val water = OpenWater()
        assertFalse(water.take())
        repeat(5) { water.request() }
        assertTrue(water.take())
        assertFalse(water.take())
        water.request()
        assertTrue(water.take())
    }

    /** Only the action and the flags are read: extras and data can't matter if nothing looks at them. */
    @Test
    fun theActivityReadsNoExtraDataOrCaller() {
        val code = File("src/main/kotlin/com/nextrep/nextrep").let { dir ->
            listOf("MainActivity.kt", "OpenWater.kt", "NextRepEngine.kt").associateWith { name ->
                File(dir, name).readLines()
                    .filterNot { it.trimStart().startsWith("*") || it.trimStart().startsWith("//") || it.trimStart().startsWith("/**") }
                    .joinToString("\n")
            }
        }
        for ((name, text) in code) {
            for (api in listOf("getStringExtra", "getIntExtra", "getLongExtra", ".extras", "Extra(", ".data", "callingActivity", "referrer")) {
                assertFalse("$name reads $api", text.contains(api))
            }
        }
        assertEquals("com.nextrep.nextrep.action.OPEN_WATER", OpenWater.ACTION)
        // Noted before the engine hears of this activity (super.onCreate attaches it).
        val create = code.getValue("MainActivity.kt").substringAfter("override fun onCreate(").substringBefore("\n    }")
        assertTrue(create.indexOf("openWaterLaunched()") in 0 until create.indexOf("super.onCreate("))
    }

    /**
     * Another app can add Flutter's `route` extra or a URI to the action.
     * Neither reaches Flutter, at launch or while running (found on a
     * device in 13I-B: a cold start opened "That page isn't available").
     */
    @Test
    fun flutterNeverSeesTheOriginalIntent() {
        val main = File("src/main/kotlin/com/nextrep/nextrep/MainActivity.kt").readText()
        val create = main.substringAfter("override fun onCreate(").substringBefore("\n    }")
        val replaced = create.indexOf("intent = OpenWater.plainLaunch(launch)")
        assertTrue(replaced in 0 until create.indexOf("super.onCreate("))
        assertTrue("super.onNewIntent(if (intent.action == OpenWater.ACTION) OpenWater.plainLaunch(intent) else intent)" in main)
        val plain = File("src/main/kotlin/com/nextrep/nextrep/OpenWater.kt").readText()
            .substringAfter("fun plainLaunch(").substringBefore("\n    }")
        assertTrue("Intent(Intent.ACTION_MAIN).setComponent(intent.component).setFlags(intent.flags)" in plain)
        assertFalse("copies the original intent", "Intent(intent)" in plain)
    }
}
