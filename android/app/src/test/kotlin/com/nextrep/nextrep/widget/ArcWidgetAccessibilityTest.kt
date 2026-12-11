package com.nextrep.nextrep.widget

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.w3c.dom.Element
import java.io.File
import javax.xml.parsers.DocumentBuilderFactory

/**
 * Phase 13E2 review, F4: TalkBack meets a widget as one control with one
 * summary (spec § 22). In every layout the renderer uses, the root is the
 * only focusable view and every child is hidden from accessibility, so no
 * row is read separately or twice; the summary set on the root carries
 * no identifier, stamp or raw value. The emulator TalkBack run on API 36
 * observed exactly this; these tests keep the layouts and the summary
 * from drifting from it.
 */
class ArcWidgetAccessibilityTest {
    private val android = "http://schemas.android.com/apk/res/android"
    private val layouts = listOf("narrow", "wide", "large", "compact")

    private fun layout(name: String): Element {
        // Gradle runs unit tests in the module directory.
        val file = File("src/main/res/layout/arc_widget_$name.xml")
        assertTrue("${file.absolutePath} exists", file.exists())
        return DocumentBuilderFactory.newInstance()
            .apply { isNamespaceAware = true }
            .newDocumentBuilder()
            .parse(file)
            .documentElement
    }

    private fun Element.attr(name: String): String = getAttributeNS(android, name)

    private fun Element.elements(): List<Element> =
        (0 until childNodes.length).map { childNodes.item(it) }.filterIsInstance<Element>()

    private fun Element.describe() = "$tagName ${attr("id")}".trim()

    @Test
    fun theRootIsTheOnlyFocusableViewInEveryLayout() {
        for (name in layouts) {
            val root = layout(name)
            assertEquals(name, "@+id/arc_root", root.attr("id"))
            assertEquals(name, "true", root.attr("focusable"))
            fun walk(parent: Element) {
                for (child in parent.elements()) {
                    assertFalse("$name: ${child.describe()} is focusable", child.attr("focusable") == "true")
                    assertFalse("$name: ${child.describe()} is clickable", child.attr("clickable") == "true")
                    walk(child)
                }
            }
            walk(root)
        }
    }

    @Test
    fun everyChildIsHiddenFromAccessibilitySoOnlyTheSummaryIsRead() {
        for (name in layouts) {
            fun walk(parent: Element, hiddenByAncestor: Boolean) {
                for (child in parent.elements()) {
                    val own = child.attr("importantForAccessibility")
                    assertTrue(
                        "$name: ${child.describe()} is exposed to accessibility",
                        hiddenByAncestor || own == "no" || own == "noHideDescendants",
                    )
                    walk(child, hiddenByAncestor || own == "noHideDescendants")
                }
            }
            walk(layout(name), hiddenByAncestor = false)
        }
    }

    @Test
    fun theSummaryCarriesNoIdentifierStampOrRawValue() {
        val isoDate = Regex("""\d{4}-\d{2}-\d{2}""")
        val longNumber = Regex("""\d{5,}""")
        val internals = listOf("token", "stamp", "null", "schema", "generated", "{", "}", "_", "=")
        val sizes = listOf(165f to 94.9f, 346f to 94.9f, 165f to 214f, 346f to 214f, 142f to 80f)
        for ((state, content) in SizingStates.all) {
            for ((w, h) in sizes) {
                for (scale in listOf(1f, 2f)) {
                    val spoken = ArcWidgetPresenter.spoken(content, ArcWidgetSizing.fit(content, w, h, RobotoMetrics(scale)))
                    val where = "$state ${w}x$h at $scale: $spoken"
                    assertTrue(where, spoken.startsWith("NextRep. "))
                    assertFalse(where, isoDate.containsMatchIn(spoken))
                    assertFalse(where, longNumber.containsMatchIn(spoken))
                    for (word in internals) assertFalse("$where contains $word", spoken.contains(word, ignoreCase = true))
                }
            }
        }
    }
}
