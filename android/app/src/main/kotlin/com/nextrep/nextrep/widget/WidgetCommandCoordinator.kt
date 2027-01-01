package com.nextrep.nextrep.widget

import java.util.concurrent.Executor

/** What a publish job asks the engine doing NextRep's work for. */
internal sealed class BuildResult {
    data class Built(val json: String) : BuildResult()

    /** Nothing can build it yet (the engine is starting, or H9 kept the database closed). */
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
 * The process-level owner of the widget files (ANDROID_WIDGET_SPEC
 * § 6.6.1): the snapshot, and a command marker an older development build
 * may have left. It runs no command: Phase 13I-B removed the interactive
 * widget's, and with it the render token and the marker's only writer
 * (the class keeps its name from then).
 *
 * * **P, publish:** ask the engine to build a snapshot from storage, check
 *   it, write it atomically ([AtomicSnapshotStore]) exactly as built and
 *   re-render every instance. A marker found at the job's start belongs to
 *   a process of the interactive build that is gone (no code of this build
 *   writes one, and an app update ends the old process), so its
 *   transaction has ended either way: the marker is deleted once a
 *   snapshot built from storage is published (M4, M5). It is never
 *   replayed.
 * * **X, invalidate:** delete the snapshot before a destructive operation
 *   (restore, Restart, Arc deletion, Cancel Setup) and hold publications
 *   until that operation's [release], so none can put the old Arc back
 *   meanwhile. Re-renders every instance ("Open NextRep").
 *
 * Rules:
 *
 * * **M1, one owner.** Only this object writes the files. Renders only
 *   read ([WidgetFileReader]).
 * * **M2, one job at a time, in arrival order**, on [executor] (one
 *   thread). Publish requests that arrive while a publish job is queued
 *   and not yet started coalesce into it; a request that arrives while a
 *   publish job is already reading storage gets a new job after it.
 * * **No retry, no polling.** A failed job writes nothing more and isn't
 *   repeated: the previous snapshot stays (dated), and the next trigger
 *   asks again. A marker that couldn't be removed stays, so every render
 *   shows today's Water as uncertain until a later publication removes it.
 *
 * Failure boundaries (13E2 review, F3):
 *
 * * **A job never ends the process or the queue.** Anything a job's
 *   storage, build or render step throws is caught, traced (stage and
 *   exception class only) and ends that job; the next job runs.
 * * **Every invalidation answers exactly once.**
 * * **No hold outlives its operation.**
 *
 * Nothing here blocks the main thread: requests only enqueue, and the
 * engine's replies arrive on the main thread without needing [lock].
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
    private val reader = WidgetFileReader(store.files)

    // Guarded by [lock].
    private var source: SnapshotSource? = null
    private var publishQueued = false
    private val queuedReasons = mutableListOf<String>()
    private val holds = mutableSetOf<Long>()

    /** The engine's bridge attached (the engine was created). */
    fun attach(newSource: SnapshotSource) = synchronized(lock) {
        source = newSource
        trace("engine attached")
    }

    /**
     * The engine went away. Its pending build is released by
     * the source itself; a hold it took dies with it (its Dart side can no
     * longer release it), and the next engine's launch publishes.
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
        val leftover = reader.marker() != MarkerState.ABSENT
        if (!publishFromStorage(engine)) return
        if (leftover) removeMarker()
        rendered("P")
    }

    /**
     * Builds the snapshot from storage in Dart and publishes it as built.
     * True only when the publication is established (renamed and the
     * directory synced). On a directory-sync failure the new file is what
     * renders read, so every instance is re-rendered, but the publication
     * isn't claimed.
     */
    private fun publishFromStorage(engine: SnapshotSource): Boolean {
        val json = when (val built = engine.build(buildTimeoutMs)) {
            is BuildResult.Built -> built.json
            BuildResult.NotReady -> {
                trace("P skipped: engine not ready")
                return false
            }
            is BuildResult.Failed -> {
                trace("P failed: build ${built.reason}")
                return false
            }
        }
        val bytes = json.toByteArray(Charsets.UTF_8)
        val checked = ArcSnapshotParser.parse(bytes)
        if (checked !is SnapshotRead.Valid) {
            trace("P refused: ${(checked as? SnapshotRead.Invalid)?.reason ?: "missing"}")
            return false
        }
        if (checked.snapshot.needsUpdate || checked.snapshot.renderToken != null) {
            // Fields of the interactive build: nothing sets them any more.
            trace("P refused: token or blocked set by the builder")
            return false
        }
        return when (val result = store.publish(bytes)) {
            StoreResult.Done -> {
                trace("P published ${checked.snapshot.generatedOn} ${bytes.size}B")
                true
            }
            is StoreResult.Failed -> {
                trace("P failed: ${result.stage} ${result.error}")
                if (result.stage == StoreStage.DIRECTORY_SYNC) rendered("P")
                false
            }
        }
    }

    /** Deletes a leftover marker once storage has been published over it (M4, M5). */
    private fun removeMarker() = trace(
        when (val deleted = store.deleteMarker()) {
            StoreResult.Done -> "P recovery: marker deleted"
            is StoreResult.Failed -> "P recovery: marker not deleted (${deleted.stage})"
        },
    )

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
