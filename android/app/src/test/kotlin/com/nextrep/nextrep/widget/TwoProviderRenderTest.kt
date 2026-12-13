package com.nextrep.nextrep.widget

import com.nextrep.nextrep.widget.SnapshotFixture.GENERATED
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.nio.file.Files
import java.util.Collections
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.concurrent.thread

/**
 * Both widgets through the process's one [SerialRenderer] (13E3, prompt
 * § 20, § 27): one lock across both providers and the "Logging…"
 * renders, one midnight alarm for both populations, and the "+1"
 * PendingIntent drawn or cancelled with each render.
 */
class TwoProviderRenderTest {
    private val root = Files.createTempDirectory("two-providers").toFile()
    private val files = WidgetFiles(root).also { it.dir.mkdirs() }
    private val water = QuickHydrationState()
    private val token = "AbCdEfGhIjKlMnOpQrSt-_"

    private inner class Host : RenderHost {
        @Volatile var arc = intArrayOf(1)
        @Volatile var waterBound = intArrayOf(41, 42)
        val shown = ConcurrentHashMap<Int, WaterWidgetContent>()

        /** Live "+1" PendingIntents by instance, with the command each carries. */
        val pressable = ConcurrentHashMap<Int, WidgetCommand>()
        val events: MutableList<String> = Collections.synchronizedList(mutableListOf())
        var alarm = false

        @Volatile var stallAfterWaterRead: (() -> Unit)? = null

        override fun boundIds() = arc.copyOf()

        override fun content(): ArcWidgetContent {
            val reader = WidgetFileReader(files)
            return ArcWidgetPresenter.present(reader.read(), reader.marker(), GENERATED)
        }

        override fun deliver(id: Int, content: ArcWidgetContent) {
            events += "arc $id ${content.state}"
        }

        override fun scheduleMidnight() {
            alarm = true
        }

        override fun cancelMidnight() {
            alarm = false
        }

        override fun waterIds() = waterBound.copyOf()

        override fun waterInputs(): WaterInputs {
            val reader = WidgetFileReader(files)
            val inputs = WaterInputs(reader.read(), reader.marker(), GENERATED, water.notice, water.loggingIds())
            events += "${Thread.currentThread().name} water read"
            stallAfterWaterRead?.let {
                stallAfterWaterRead = null
                it()
            }
            return inputs
        }

        override fun deliverWater(id: Int, content: WaterWidgetContent) {
            shown[id] = content
            val action = content.action
            if (action != null) pressable[id] = action.command(id) else pressable.remove(id)
            events += "${Thread.currentThread().name} water $id ${content.state}"
        }
    }

    private val host = Host()
    private val serial = SerialRenderer(host)

    @After
    fun cleanUp() {
        root.deleteRecursively()
    }

    private fun publish(value: Int = 3, renderToken: String = token) =
        files.snapshot.writeText(SnapshotFixture.json(renderToken = renderToken, waterValue = value))

    @Test
    fun oneRenderCoversBothProvidersAndEachWaterInstanceGetsItsOwnCommand() {
        publish()
        serial.renderAll("publish")
        assertTrue(host.events.contains("arc 1 ACTIVE"))
        assertEquals(41, host.pressable.getValue(41).widgetId)
        assertEquals(42, host.pressable.getValue(42).widgetId)
        assertEquals(token, host.pressable.getValue(41).renderToken)
        assertTrue(host.alarm)
    }

    @Test
    fun loggingIsShownOnlyOnTheTappedInstanceAndWithdrawsItsButton() {
        publish()
        serial.renderAll("publish")
        water.startLogging(41)
        serial.renderOne(41, "logging")
        assertEquals(WaterWidgetState.LOGGING, host.shown.getValue(41).state)
        assertNull(host.pressable[41])
        assertEquals(WaterWidgetState.ACTIVE, host.shown.getValue(42).state)
        water.stopLogging(41)
        serial.renderAll("C")
        assertNotNull(host.pressable[41])
    }

    @Test
    fun aMarkerWithdrawsEveryButtonAndTheArcCounts() {
        publish()
        serial.renderAll("publish")
        files.marker.writeText("{}")
        serial.renderAll("C marker")
        assertTrue(host.pressable.isEmpty())
        assertTrue(host.shown.values.all { it.state == WaterWidgetState.UNCERTAIN })
        assertTrue(host.events.contains("arc 1 UNCERTAIN"))
    }

    @Test
    fun aRenderThatReadBeforeTheMarkerCantRestoreTheButtonAfterTheMarkersRender() {
        publish()
        val stalled = CountDownLatch(1)
        val resume = CountDownLatch(1)
        host.stallAfterWaterRead = {
            stalled.countDown()
            resume.await(5, TimeUnit.SECONDS)
        }
        // The launcher's update reads the files before the marker…
        val launcher = thread(name = "main") { serial.renderAll("update") }
        assertTrue(stalled.await(5, TimeUnit.SECONDS))
        // …the job writes the marker and renders (it waits for the lock).
        files.marker.writeText("{}")
        val job = thread(name = "job") { serial.renderAll("C marker") }
        Thread.sleep(100)
        assertFalse("the job's render waits for the stalled one", host.events.any { it.startsWith("job water read") })
        resume.countDown()
        launcher.join(5000)
        job.join(5000)
        assertTrue(host.pressable.isEmpty())
        assertTrue(host.shown.values.all { it.state == WaterWidgetState.UNCERTAIN })
        val lastMain = host.events.indexOfLast { it.startsWith("main water") }
        val firstJob = host.events.indexOfFirst { it.startsWith("job water") }
        assertTrue(lastMain < firstJob)
    }

    @Test
    fun aRotatedTokenReplacesEveryInstancesCommand() {
        publish()
        serial.renderAll("publish")
        val rotated = "ZyXwVuTsRqPoNmLkJiHgF_"
        publish(value = 4, renderToken = rotated)
        serial.renderAll("publish")
        assertEquals(rotated, host.pressable.getValue(41).renderToken)
        assertEquals(4, host.pressable.getValue(42).value)
    }

    @Test
    fun theAlarmFollowsBothPopulations() {
        publish()
        serial.renderAll("publish")
        assertTrue(host.alarm)
        host.arc = IntArray(0)
        serial.instancesRemoved("arc deleted")
        assertTrue("a Water widget remains", host.alarm)
        serial.renderAll("midnight")
        assertTrue(host.alarm)
        host.waterBound = IntArray(0)
        serial.instancesRemoved("water deleted")
        assertFalse(host.alarm)

        host.waterBound = intArrayOf(41)
        serial.renderAll("update")
        assertTrue(host.alarm)
        host.arc = intArrayOf(1)
        host.waterBound = IntArray(0)
        serial.instancesRemoved("water deleted")
        assertTrue("an Arc widget remains", host.alarm)
    }

    @Test
    fun aResizeOfAnUnboundIdRendersNothing() {
        publish()
        assertEquals(RenderOutcome(0, 0, 0), serial.renderOne(99, "resize"))
        assertTrue(host.events.isEmpty())
    }

    @Test
    fun aFailedWaterDeliveryDoesntStopTheOthers() {
        publish()
        val failing = object : RenderHost by host {
            override fun deliverWater(id: Int, content: WaterWidgetContent) {
                if (id == 41) throw IllegalStateException("launcher")
                host.deliverWater(id, content)
            }
        }
        val outcome = SerialRenderer(failing).renderAll("publish")
        assertEquals(RenderOutcome(3, 2, 1, "deliver IllegalStateException"), outcome)
        assertNotNull(host.pressable[42])
    }
}
