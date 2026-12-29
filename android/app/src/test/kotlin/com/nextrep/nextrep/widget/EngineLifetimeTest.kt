package com.nextrep.nextrep.widget

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * NextRep's engine lives as long as its process (13E3, A2): cached, never
 * destroyed with an activity, never destroyed by NextRep and never one of
 * a group. Since Phase 13I-B only MainActivity creates it: nothing in the
 * widget package, no receiver and no worker can start Dart.
 */
class EngineLifetimeTest {
    private val sources = File("src/main/kotlin/com/nextrep/nextrep").let { main ->
        main.walkTopDown().filter { it.extension == "kt" }.associate { file ->
            file.relativeTo(main).path to file.readText().lines()
                .filterNot { it.trimStart().startsWith("*") || it.trimStart().startsWith("//") || it.trimStart().startsWith("/**") }
                .joinToString("\n")
        }
    }

    @Test
    fun theEngineIsNeverDestroyedByNextRep() {
        assertTrue(sources.size > 10)
        for ((path, code) in sources) {
            assertFalse("$path destroys an engine", Regex("""\.destroy\(\)""").containsMatchIn(code))
            assertFalse("$path uses an engine group", code.contains("FlutterEngineGroup"))
            assertFalse("$path detaches from the cache", Regex("""FlutterEngineCache[\s\S]{0,40}\.clear\(""").containsMatchIn(code))
        }
        assertTrue(sources.getValue("MainActivity.kt").contains("override fun shouldDestroyEngineWithHost(): Boolean = false"))
        assertTrue(sources.getValue("MainActivity.kt").contains("NextRepEngine.obtainForActivity"))
        assertEquals(1, Regex("""FlutterEngine\(app\)""").findAll(sources.getValue("NextRepEngine.kt")).count())
        val dispose = sources.getValue("widget/WidgetChannel.kt").substringAfter("fun dispose() {").substringBefore("}")
        assertTrue("detached before a waiting build is released", dispose.indexOf("coordinator.detach(this)") in 0 until dispose.indexOf("waits.dispose()"))
    }

    @Test
    fun onlyMainActivityCreatesTheEngineAndNothingRunsDartHeadless() {
        fun filesWith(text: String) = sources.filterValues { it.contains(text) }.keys
        assertEquals(setOf("MainActivity.kt", "NextRepEngine.kt"), filesWith("obtainForActivity"))
        assertEquals(setOf("NextRepEngine.kt"), filesWith("FlutterEngine(app)"))
        assertEquals(emptySet<String>(), filesWith("executeDartEntrypoint"))
        assertEquals(emptySet<String>(), filesWith("executeDartCallback"))
        assertTrue(filesWith("NextRepEngine").none { it.startsWith("widget/") || it.startsWith("focusguard/") })
    }
}
