package com.nextrep.nextrep.widget

/**
 * What one render needs from Android, so its ordering can be tested on the
 * JVM: the bound instances, today's content from the files, delivery to the
 * launcher, and the midnight alarm.
 */
internal interface RenderHost {
    fun boundIds(): IntArray

    /** Reads the snapshot and the marker, and presents today's entry. Read only (M6). */
    fun content(): ArcWidgetContent

    /** Builds the views for [id] and hands them to `AppWidgetManager`. */
    fun deliver(id: Int, content: ArcWidgetContent)

    fun scheduleMidnight()

    fun cancelMidnight()

    /** Quick Hydration's bound instances (13E3). None by default (13E2 hosts). */
    fun waterIds(): IntArray = IntArray(0)

    /** One read of the files, the notice and the logging instances, for one render. Read only (M6). */
    fun waterInputs(): WaterInputs = error("no Quick Hydration")

    /**
     * Builds the views for Quick Hydration instance [id] and hands them to
     * `AppWidgetManager`; creates its "+1" PendingIntent when [content]
     * offers it, and cancels it when not (H3, M8).
     */
    fun deliverWater(id: Int, content: WaterWidgetContent) = Unit
}

/** Everything a Quick Hydration render reads, read once per render. */
internal data class WaterInputs(
    val read: SnapshotRead,
    val marker: MarkerState,
    val today: java.time.LocalDate,
    val notice: WaterNotice?,
    val logging: Set<Int>,
) {
    fun contentFor(id: Int) = QuickHydrationPresenter.present(read, marker, today, notice, id in logging)
}

/** How one render went. [failed] counts instances whose delivery threw; [error] is a stage and an exception class, never content. */
internal data class RenderOutcome(val instances: Int, val delivered: Int, val failed: Int, val error: String? = null) {
    val ok get() = failed == 0 && error == null

    operator fun plus(other: RenderOutcome) = RenderOutcome(
        instances + other.instances,
        delivered + other.delivered,
        failed + other.failed,
        error ?: other.error,
    )
}

/**
 * The one render path of the process (Phase 13E2 review, F2), for both
 * providers (13E3): Arc Progress and Quick Hydration render under the
 * same lock, from the same read of the files, and share one midnight
 * alarm, scheduled while an instance of either is bound.
 *
 * Every render, from the coordinator's thread (after a publication or an
 * invalidation) or from the provider on the main thread (a launcher
 * update, a resize, a time or time-zone change, the midnight alarm), runs
 * under one lock, from reading the files to the last
 * `AppWidgetManager.updateAppWidget` call:
 *
 * * **Delivery order is read order.** A render that read an older file
 *   has finished delivering before a later render reads. A render that
 *   read the snapshot before an invalidation therefore can't deliver old
 *   progress after the invalidation's "Open NextRep" render, and a
 *   resize, the midnight alarm or a time change can't deliver an older
 *   publication after a newer one. Each file change is followed by a
 *   render that reads it, so the last render delivered shows the last
 *   file written.
 * * **The alarm follows the population, under the same lock.** A render
 *   schedules the midnight alarm only while instances are bound, and
 *   checks again after it has scheduled; removing the last instance
 *   cancels it under the lock. A render that saw an instance which was
 *   removed meanwhile can't leave an alarm behind.
 *
 * The lock is held only while reading two small files and handing views
 * to the system (milliseconds); nothing under it waits for Flutter, the
 * coordinator or the main thread, so it can't deadlock with either. The
 * main thread may wait for one render in progress on the coordinator's
 * thread.
 *
 * What the launcher then does with the views (caching, retention, its
 * own redraw timing) is outside the app and not covered here.
 *
 * Read only: it never writes, renames or deletes a file (M1, M6). A render
 * that throws is reported in its [RenderOutcome], never thrown to the
 * caller: a widget render must not crash the app or end a coordinator job
 * early.
 */
internal class SerialRenderer(private val host: RenderHost, private val trace: (String) -> Unit = {}) {
    private val lock = Any()

    /** Every bound instance of both providers, from one read of the files. */
    fun renderAll(reason: String): RenderOutcome = synchronized(lock) {
        guarded(reason) {
            val arc = host.boundIds()
            val water = host.waterIds()
            if (arc.isEmpty() && water.isEmpty()) {
                host.cancelMidnight()
                return@guarded RenderOutcome(0, 0, 0)
            }
            var outcome = RenderOutcome(0, 0, 0)
            if (arc.isNotEmpty()) outcome += deliver(arc, host.content(), reason)
            if (water.isNotEmpty()) outcome += deliverWater(water, host.waterInputs(), reason)
            alarm(reason)
            outcome
        }
    }

    /** One instance (a resize, or "Logging…" on the tapped one); ignored unless it is bound. */
    fun renderOne(appWidgetId: Int, reason: String): RenderOutcome = synchronized(lock) {
        guarded(reason) {
            val outcome = when (appWidgetId) {
                in host.boundIds() -> deliver(intArrayOf(appWidgetId), host.content(), reason)
                in host.waterIds() -> deliverWater(intArrayOf(appWidgetId), host.waterInputs(), reason)
                else -> return@guarded RenderOutcome(0, 0, 0)
            }
            alarm(reason)
            outcome
        }
    }

    /** Instances were removed: the alarm goes with the last one of either provider. */
    fun instancesRemoved(reason: String) = synchronized(lock) {
        guarded(reason) {
            if (host.boundIds().isEmpty() && host.waterIds().isEmpty()) {
                host.cancelMidnight()
                trace("alarm cancelled ($reason)")
            }
            RenderOutcome(0, 0, 0)
        }
    }

    private fun deliver(ids: IntArray, content: ArcWidgetContent, reason: String): RenderOutcome {
        var failed = 0
        var error: String? = null
        for (id in ids) {
            try {
                host.deliver(id, content)
            } catch (e: RuntimeException) {
                failed++
                error = "deliver ${e.javaClass.simpleName}"
            }
        }
        trace("render $reason: ${content.state} to ${ids.size - failed} of ${ids.size}")
        return RenderOutcome(ids.size, ids.size - failed, failed, error)
    }

    private fun deliverWater(ids: IntArray, inputs: WaterInputs, reason: String): RenderOutcome {
        var failed = 0
        var error: String? = null
        val states = mutableListOf<WaterWidgetState>()
        for (id in ids) {
            try {
                val content = inputs.contentFor(id)
                states += content.state
                host.deliverWater(id, content)
            } catch (e: RuntimeException) {
                failed++
                error = "deliver ${e.javaClass.simpleName}"
            }
        }
        trace("water render $reason: ${states.distinct().joinToString("/")} to ${ids.size - failed} of ${ids.size}")
        return RenderOutcome(ids.size, ids.size - failed, failed, error)
    }

    /** The alarm follows the population: scheduled after a render, cancelled if the last instance went meanwhile. */
    private fun alarm(reason: String) {
        host.scheduleMidnight()
        if (host.boundIds().isEmpty() && host.waterIds().isEmpty()) {
            host.cancelMidnight()
            trace("alarm cancelled after render ($reason)")
        }
    }

    private inline fun guarded(reason: String, body: () -> RenderOutcome): RenderOutcome = try {
        body()
    } catch (e: RuntimeException) {
        trace("render $reason failed: ${e.javaClass.simpleName}")
        RenderOutcome(0, 0, 0, "render ${e.javaClass.simpleName}")
    }
}
