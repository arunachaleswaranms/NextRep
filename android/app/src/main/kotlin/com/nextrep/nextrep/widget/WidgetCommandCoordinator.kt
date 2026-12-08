package com.nextrep.nextrep.widget

import java.util.concurrent.Executor

/** What a publish job asks the engine doing NextRep's work for. */
internal sealed class BuildResult {
    data class Built(val json: String) : BuildResult()

    /** No routed app is attached (the engine is starting, or restarting after a restore). */
    object NotReady : BuildResult()

    data class Failed(val reason: String) : BuildResult()
}

/**
 * The engine side of a publish job: builds the snapshot from the database
 * in Dart. [build] blocks the **coordinator's** thread until the engine
 * replies or [timeoutMs] passes; it never runs on, or blocks, the main
 * thread, and it never needs the coordinator's lock to reply.
 */
internal interface SnapshotSource {
    fun build(timeoutMs: Long): BuildResult
}

/**
 * The process-level owner of the widget's snapshot (ANDROID_WIDGET_SPEC
 * § 6.6.1). Phase 13E2 has two job kinds; 13E3 adds C (command) jobs to
 * this same queue without changing any trigger (M10).
 *
 * * **P, publish:** ask the engine to build a snapshot from storage, check
 *   it, write it atomically ([AtomicSnapshotStore]) and re-render every
 *   Arc Progress instance. The snapshot is built inside the job that
 *   writes it, so an older build can never overwrite a newer one (M9).
 * * **X, invalidate:** delete the snapshot before a destructive operation
 *   (restore, Restart, Arc deletion, Cancel Setup) and hold publications
 *   until that operation's [release], so none can put the old Arc back
 *   meanwhile. Re-renders every instance ("Open NextRep").
 *
 * Rules:
 *
 * * **M1, one owner.** Only this object holds the writer. Renders only
 *   read ([WidgetFileReader]).
 * * **M2, one job at a time, in arrival order**, on [executor] (one
 *   thread). Publish requests that arrive while a publish job is queued
 *   and not yet started coalesce into it; a request that arrives while a
 *   publish job is already reading storage gets a new job after it.
 * * **No retry, no polling.** A failed job writes nothing more and isn't
 *   repeated: the previous snapshot stays (dated), and the next trigger
 *   asks again.
 * * **Markers (13E2).** A command marker is never created, read for
 *   decisions, or deleted here. Deleting one is a 13E3 recovery step that
 *   needs a new render token and a reminder reconcile (M4, M5); until
 *   then a marker, if one exists, keeps today uncertain on every render.
 *
 * Failure boundaries (13E2 review, F3):
 *
 * * **A job never ends the process or the queue.** Anything a job's
 *   storage, build or render step throws is caught, traced (stage and
 *   exception class only) and ends that job; the next job runs.
 * * **Every invalidation answers exactly once.** [invalidate]'s `done`
 *   is called once, whatever fails: `true` only once the snapshot's
 *   deletion is established (its hold is then on), `false` otherwise (no
 *   hold is taken). The invalidation render's outcome doesn't change the
 *   answer: the file is gone, so every later render, in this process or
 *   the next, shows "Open NextRep". A render that couldn't be delivered
 *   is traced, and the launcher may keep the previous view until the
 *   next render (the release's publish).
 * * **No hold outlives its operation.** A hold ends with its [release]
 *   (Dart releases after the operation, and after a failed or timed-out
 *   invalidation, which the queue orders after the late deletion), or
 *   with the engine ([detach]).
 *
 * Nothing here blocks the main thread: requests only enqueue, and the
 * engine's reply arrives on the main thread without needing [lock].
 */
internal class WidgetCommandCoordinator(
    private val store: AtomicSnapshotStore,
    /** Renders every instance through the process's [SerialRenderer]; never throws (its outcome says how it went). */
    private val render: (reason: String) -> RenderOutcome,
    private val executor: Executor,
    private val trace: (String) -> Unit = {},
    private val buildTimeoutMs: Long = BUILD_TIMEOUT_MS,
) {
    private val lock = Any()

    // Guarded by [lock].
    private var source: SnapshotSource? = null
    private var publishQueued = false
    private val queuedReasons = mutableListOf<String>()
    private val holds = mutableSetOf<Long>()

    /** The engine's bridge attached (MainActivity configured its engine). */
    fun attach(newSource: SnapshotSource) = synchronized(lock) {
        source = newSource
        trace("engine attached")
    }

    /**
     * The engine went away. Its pending build is released by the source
     * itself; a hold it took dies with it (its Dart side can no longer
     * release it), and the next engine's launch publishes.
     */
    fun detach(oldSource: SnapshotSource) = synchronized(lock) {
        if (source === oldSource) {
            source = null
            if (holds.isNotEmpty()) trace("hold dropped with the engine")
            holds.clear()
            trace("engine detached")
        }
    }

    fun requestPublish(reason: String) {
        val enqueue = synchronized(lock) {
            queuedReasons += reason
            if (publishQueued) {
                trace("P coalesced ($reason)")
                false
            } else {
                publishQueued = true
                true
            }
        }
        if (enqueue) {
            trace("P queued ($reason)")
            executor.execute { job("P") { publishJob() } }
        }
    }

    /**
     * Deletes the snapshot after any job in progress, then calls [done]
     * (on the coordinator's thread) with whether the deletion is
     * established. Only then does [hold] begin.
     */
    fun invalidate(hold: Long, reason: String, done: (Boolean) -> Unit) {
        trace("X queued ($reason)")
        executor.execute { invalidateJob(hold, reason, done) }
    }

    /** Runs one job's body; whatever it throws ends this job only, never the thread or the process. */
    private inline fun job(kind: String, body: () -> Unit) {
        try {
            body()
        } catch (e: Exception) {
            trace("$kind failed: ${e.javaClass.simpleName}")
        }
    }

    private fun rendered(reason: String) {
        val outcome = try {
            render(reason)
        } catch (e: Exception) {
            RenderOutcome(0, 0, 0, "render ${e.javaClass.simpleName}")
        }
        trace(
            if (outcome.ok) {
                "$reason rendered (${outcome.delivered} of ${outcome.instances})"
            } else {
                "$reason render not delivered: ${outcome.error} (${outcome.delivered} of ${outcome.instances})"
            },
        )
    }

    /**
     * Ends [hold] (if it was taken; never another), after any job in
     * progress, and asks for a publish.
     */
    fun release(hold: Long, reason: String) {
        trace("release queued ($reason)")
        executor.execute {
            job("release") {
                val held = synchronized(lock) { holds.remove(hold) }
                trace(if (held) "hold released ($reason)" else "release: no such hold ($reason)")
            }
            requestPublish("release:$reason")
        }
    }

    /** For tests and the trace: how many holds are in force. */
    internal val holdCount get() = synchronized(lock) { holds.size }

    private fun publishJob() {
        val (reasons, held, engine) = synchronized(lock) {
            publishQueued = false
            val r = queuedReasons.toList()
            queuedReasons.clear()
            Triple(r, holds.isNotEmpty(), source)
        }
        trace("P start ${reasons.joinToString(",")}")
        if (held) {
            // Released holds always publish afterwards; nothing is lost.
            trace("P deferred: invalidation hold")
            return
        }
        if (engine == null) {
            trace("P skipped: no engine")
            return
        }
        val json = when (val built = engine.build(buildTimeoutMs)) {
            is BuildResult.Built -> built.json
            BuildResult.NotReady -> {
                trace("P skipped: engine not ready")
                return
            }
            is BuildResult.Failed -> {
                trace("P failed: build ${built.reason}")
                return
            }
        }
        val bytes = json.toByteArray(Charsets.UTF_8)
        val checked = ArcSnapshotParser.parse(bytes)
        if (checked !is SnapshotRead.Valid) {
            trace("P refused: ${(checked as? SnapshotRead.Invalid)?.reason ?: "missing"}")
            return
        }
        when (val result = store.publish(bytes)) {
            StoreResult.Done -> {
                trace("P published ${checked.snapshot.generatedOn} ${bytes.size}B")
                rendered("P")
            }
            is StoreResult.Failed -> {
                trace("P failed: ${result.stage} ${result.error}")
                // After the rename the new file is what renders read; a
                // missing directory sync is reported, never hidden.
                if (result.stage == StoreStage.DIRECTORY_SYNC) rendered("P")
            }
        }
    }

    private fun invalidateJob(hold: Long, reason: String, done: (Boolean) -> Unit) {
        trace("X start ($reason)")
        val result = try {
            store.invalidate()
        } catch (e: Exception) {
            // Not established: the operation must not run (the file may
            // still be there).
            StoreResult.Failed(StoreStage.DELETE, e.javaClass.simpleName)
        }
        val deleted = result == StoreResult.Done
        if (deleted) {
            synchronized(lock) { holds += hold }
            trace("X deleted; hold on")
        } else {
            val failed = result as StoreResult.Failed
            trace("X failed: ${failed.stage} ${failed.error}")
        }
        // Withdraw what the widgets show before answering, so the
        // operation starts only after this render was handed over.
        rendered("X")
        try {
            done(deleted)
        } catch (e: Exception) {
            // Dart then times out, refuses the operation and releases the
            // hold (its release runs after this job).
            trace("X answer failed: ${e.javaClass.simpleName}")
        }
    }

    companion object {
        /** How long a publish job waits for the engine's snapshot. */
        const val BUILD_TIMEOUT_MS = 10_000L
    }
}
