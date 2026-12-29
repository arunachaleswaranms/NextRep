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

    /** NextRep Water's bound instances (13E3). None by default (13E2 hosts). */
    fun waterIds(): IntArray = IntArray(0)

    /** Reads the snapshot and the marker, and presents today's Water. Read only (M6). */
    fun waterContent(): WaterWidgetContent = error("no NextRep Water")

    /** Builds the views for NextRep Water instance [id] and hands them to `AppWidgetManager`. */
    fun deliverWater(id: Int, content: WaterWidgetContent) = Unit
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
 * providers (13E3): Arc Progress and NextRep Water render under the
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
            if (water.isNotEmpty()) outcome += deliverWater(water, host.waterContent(), reason)
            alarm(reason)
            outcome
        }
    }

    /** One instance (a resize); ignored unless it is bound. */
    fun renderOne(appWidgetId: Int, reason: String): RenderOutcome = synchronized(lock) {
        guarded(reason) {
            val outcome = when (appWidgetId) {
                in host.boundIds() -> deliver(intArrayOf(appWidgetId), host.content(), reason)
                in host.waterIds() -> deliverWater(intArrayOf(appWidgetId), host.waterContent(), reason)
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

    private fun deliver(ids: IntArray, content: ArcWidgetContent, reason: String): RenderOutcome =
        each(ids, "render $reason: ${content.state}") { host.deliver(it, content) }

    private fun deliverWater(ids: IntArray, content: WaterWidgetContent, reason: String): RenderOutcome =
        each(ids, "water render $reason: ${content.state}") { host.deliverWater(it, content) }

    /** Delivers to each of [ids]; one that throws doesn't stop the others. */
    private inline fun each(ids: IntArray, what: String, deliver: (Int) -> Unit): RenderOutcome {
        var failed = 0
        var error: String? = null
        for (id in ids) {
            try {
                deliver(id)
            } catch (e: RuntimeException) {
                failed++
                error = "deliver ${e.javaClass.simpleName}"
            }
        }
        trace("$what to ${ids.size - failed} of ${ids.size}")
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
