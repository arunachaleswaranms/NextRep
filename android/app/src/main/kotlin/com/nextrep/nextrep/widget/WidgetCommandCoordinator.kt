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

/** What a command job needs from Android beyond the files (13E3); a fake in JVM tests. */
internal interface CommandEnvironment {
    /** Makes sure the engine exists, creating it headless if needed; false if it couldn't within [timeoutMs]. */
    fun ensureEngine(timeoutMs: Long): Boolean

    /** Whether [widgetId] is a bound Quick Hydration instance now (H2, H10). */
    fun isBound(widgetId: Int): Boolean

    fun newToken(): String = RenderTokens.next()

    fun newJobId(): String = RenderTokens.jobId()

    fun nowMillis(): Long = System.currentTimeMillis()

    companion object {
        /** No commands (13E2 tests): no engine to start, no instance bound. */
        val NONE = object : CommandEnvironment {
            override fun ensureEngine(timeoutMs: Long) = false

            override fun isBound(widgetId: Int) = false
        }
    }
}

/** How one command job ended, for the trace and the tests. Never data. */
internal data class CommandReport(
    /** Refusals before the marker leave this false: the token wasn't consumed. */
    val markerWritten: Boolean,
    /** The transaction's outcome, or null when no transaction was started. */
    val outcome: CommandOutcome?,
    val reason: String,
    /** A snapshot rebuilt from storage was published with a new token after the transaction. */
    val published: Boolean = false,
    /** The job's marker is gone (deleted after its publish). */
    val markerDeleted: Boolean = false,
) {
    companion object {
        fun refused(reason: String) = CommandReport(false, null, reason)
    }
}

/**
 * The process-level owner of the widget files (ANDROID_WIDGET_SPEC
 * § 6.6.1): the snapshot, the command marker and the render token.
 *
 * * **P, publish:** ask the engine to build a snapshot from storage, check
 *   it, give it a render token, write it atomically ([AtomicSnapshotStore])
 *   and re-render every instance. The token is kept unless the session,
 *   the date or today's Water version changed, or a marker is present;
 *   otherwise a new one is generated (§ 5.2). A marker present at the
 *   job's start (an ended job's or a dead process's, M4, M5) is deleted
 *   after the publish, and reminders are reconciled (C5).
 * * **X, invalidate:** delete the snapshot before a destructive operation
 *   (restore, Restart, Arc deletion, Cancel Setup) and hold publications
 *   until that operation's [release], so none can put the old Arc back
 *   meanwhile. Re-renders every instance ("Open NextRep").
 * * **C, command (13E3):** one Quick Hydration "+1", in H10's order:
 *   checks; refusal on a marker (with recovery), an unbound instance, a
 *   token that isn't current or another generation date (none of these
 *   consumes the token); the engine and H9; the marker, durable before
 *   `BEGIN` (consuming the token); the transaction in Dart, awaited until
 *   its outcome is established or the engine is gone; a publish rebuilt
 *   from storage with a new token; the marker deleted; reminders and
 *   Today in Dart. Never repeated (H4, C1).
 *
 * Rules:
 *
 * * **M1, one owner.** Only this object writes the files or generates
 *   tokens. Renders only read ([WidgetFileReader]).
 * * **M2, one job at a time, in arrival order**, on [executor] (one
 *   thread). Publish requests that arrive while a publish job is queued
 *   and not yet started coalesce into it; a request that arrives while a
 *   publish job is already reading storage gets a new job after it.
 *   Commands queue up to [MAX_QUEUED_COMMANDS]; beyond that they are
 *   refused at receipt.
 * * **M3.** A command job doesn't end while its transaction could still
 *   change: after the soft deadline it waits for Dart's reply without a
 *   limit, until the engine is gone.
 * * **Quiescence (13E3 review, F3).** A marker is recovered (published
 *   over and deleted) only where its transaction has definitely ended: a
 *   later job in a process whose engine Dart replied from, or any job of
 *   a later process. NextRep never destroys its engine (it lives as long
 *   as the process); if one is destroyed anyway, its database isolate may
 *   still be inside the transaction, and nothing this process can see
 *   says when that ends. From then on this process **never** recovers a
 *   marker ([engineDestroyed]): commands stay refused and every render
 *   shows today as uncertain, until a new process recovers it. A
 *   publish still runs (with a new token), and never deletes the marker.
 * * **No retry, no polling.** A failed job writes nothing more and isn't
 *   repeated: the previous snapshot stays (dated), and the next trigger
 *   asks again. A marker that couldn't be recovered stays, so every
 *   render shows today as uncertain until a later job recovers it.
 *
 * Failure boundaries (13E2 review, F3):
 *
 * * **A job never ends the process or the queue.** Anything a job's
 *   storage, build or render step throws is caught, traced (stage and
 *   exception class only) and ends that job; the next job runs. A command
 *   job that fails after its marker leaves the marker: unknown, never a
 *   repeat.
 * * **Every invalidation answers exactly once**, and **every command job
 *   reports exactly once** (its receiver's broadcast ends with it).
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
    private val env: CommandEnvironment = CommandEnvironment.NONE,
    val water: QuickHydrationState = QuickHydrationState(),
    private val softTimeoutMs: Long = SOFT_TIMEOUT_MS,
) {
    private val lock = Any()
    private val reader = WidgetFileReader(store.files)

    // Guarded by [lock].
    private var source: SnapshotSource? = null
    private var publishQueued = false
    private val queuedReasons = mutableListOf<String>()
    private val holds = mutableSetOf<Long>()
    private var queuedCommands = 0

    /** An engine was destroyed in this process: no marker is recovered in it again (F3). */
    @Volatile
    private var recoveryQuarantined = false

    /** The engine's bridge attached (the engine was created). */
    fun attach(newSource: SnapshotSource) = synchronized(lock) {
        source = newSource
        trace("engine attached")
    }

    /**
     * [oldSource]'s engine is being destroyed: called **before** its
     * waiting build or command is released. From now on no job in this
     * process recovers a marker; then the source is detached.
     */
    fun engineDestroyed(oldSource: SnapshotSource) {
        quarantineRecovery("engine destroyed")
        detach(oldSource)
    }

    /** For tests and the trace: whether this process may still recover a marker. */
    internal val recoversMarkers get() = !recoveryQuarantined

    private fun quarantineRecovery(why: String) {
        if (!recoveryQuarantined) trace("recovery quarantined: $why")
        recoveryQuarantined = true
    }

    /** Whether [tag]'s job may recover a marker (F3); traced when it may not. */
    private fun mayRecover(tag: String): Boolean {
        if (recoveryQuarantined) trace("$tag recovery withheld: quarantined")
        return !recoveryQuarantined
    }

    /**
     * The engine went away. Its pending build or command is released by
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

    /**
     * Queues one command (H3). Returns false, running nothing, when
     * [MAX_QUEUED_COMMANDS] are already waiting: the caller drops it and
     * re-renders. Otherwise [done] is called exactly once, on the
     * coordinator's thread, when the job ends.
     */
    fun enqueueCommand(command: WidgetCommand, done: (CommandReport) -> Unit): Boolean {
        val accepted = synchronized(lock) {
            if (queuedCommands >= MAX_QUEUED_COMMANDS) {
                false
            } else {
                queuedCommands++
                true
            }
        }
        if (!accepted) {
            trace("C dropped: queue full")
            return false
        }
        trace("C queued")
        executor.execute { commandJob(command, done) }
        return true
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
        // M4: a marker found now belongs to an ended job or a dead process.
        val recovering = reader.marker() != MarkerState.ABSENT
        if (!publishFromStorage(engine, forceRotate = recovering, tag = "P")) return
        if (recovering && mayRecover("P")) finishRecovery(engine, "P")
        // Every notice says "Open NextRep". Once the app's launch or resume
        // has published storage, the widget shows the stored value (and
        // "+1" again where it's offered) even if the version is unchanged
        // and the token kept (C4).
        if (reasons.any { it in USER_OPENED }) water.notice = null
        rendered("P")
    }

    /**
     * Builds the snapshot from storage in Dart, gives it its render token
     * and publishes it. True only when the publication is established
     * (renamed and the directory synced). On a directory-sync failure the
     * new file is what renders read, so every instance is re-rendered, but
     * the publication isn't claimed.
     */
    private fun publishFromStorage(engine: SnapshotSource, forceRotate: Boolean, tag: String): Boolean {
        val json = when (val built = engine.build(buildTimeoutMs)) {
            is BuildResult.Built -> built.json
            BuildResult.NotReady -> {
                trace("$tag skipped: engine not ready")
                return false
            }
            is BuildResult.Failed -> {
                trace("$tag failed: build ${built.reason}")
                return false
            }
        }
        val checked = ArcSnapshotParser.parse(json.toByteArray(Charsets.UTF_8))
        if (checked !is SnapshotRead.Valid) {
            trace("$tag refused: ${(checked as? SnapshotRead.Invalid)?.reason ?: "missing"}")
            return false
        }
        if (checked.snapshot.needsUpdate || checked.snapshot.renderToken != null) {
            // Dart never sets these: only this coordinator does (M1).
            trace("$tag refused: token or blocked set by the builder")
            return false
        }
        val previous = (reader.read() as? SnapshotRead.Valid)?.snapshot
        val kept = !forceRotate && keepsToken(previous, checked.snapshot)
        val token = if (kept) previous!!.renderToken!! else env.newToken()
        val bytes = withFields(json, mapOf("renderToken" to token)) ?: run {
            trace("$tag refused: could not set the token")
            return false
        }
        val final = ArcSnapshotParser.parse(bytes)
        if (final !is SnapshotRead.Valid || final.snapshot.renderToken != token) {
            trace("$tag refused: tokenized snapshot invalid")
            return false
        }
        return when (val result = store.publish(bytes)) {
            StoreResult.Done -> {
                // A notice stands until the widget shows a new state (C4).
                if (!kept) water.notice = null
                trace("$tag published ${final.snapshot.generatedOn} ${bytes.size}B token ${if (kept) "kept" else "new"}")
                true
            }
            is StoreResult.Failed -> {
                trace("$tag failed: ${result.stage} ${result.error}")
                if (result.stage == StoreStage.DIRECTORY_SYNC) rendered(tag)
                false
            }
        }
    }

    /** Deletes the marker after a recovery publish (M4, M5) and reconciles reminders (C5). */
    private fun finishRecovery(engine: SnapshotSource, tag: String): Boolean {
        val deleted = store.deleteMarker()
        if (deleted != StoreResult.Done) {
            trace("$tag recovery: marker not deleted (${(deleted as StoreResult.Failed).stage})")
            return false
        }
        trace("$tag recovery: marker deleted")
        (engine as? CommandHost)?.afterCommand(CommandOutcome.UNKNOWN.wire)
        return true
    }

    /**
     * H9: the database needs the app's launch to migrate. Rewrites the
     * current snapshot with no token and `blocked: needsUpdate`, so every
     * later render keeps "Open NextRep to finish updating" and no "+1",
     * until the app's normal launch publishes.
     */
    private fun withdrawForUpdate() {
        val bytes = reader.snapshotBytes() ?: return
        val current = ArcSnapshotParser.parse(bytes)
        if (current !is SnapshotRead.Valid || current.snapshot.needsUpdate) return
        val withdrawn = withFields(String(bytes, Charsets.UTF_8), mapOf("renderToken" to "", "blocked" to "needsUpdate"))
        val checked = withdrawn?.let { ArcSnapshotParser.parse(it) as? SnapshotRead.Valid }
        if (withdrawn == null || checked?.snapshot?.needsUpdate != true) {
            trace("H9 withdrawal refused")
            return
        }
        trace("H9 withdrawal ${if (store.publish(withdrawn) == StoreResult.Done) "written" else "failed"}")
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

    private fun commandJob(command: WidgetCommand, done: (CommandReport) -> Unit) {
        synchronized(lock) { queuedCommands-- }
        trace("C start")
        val report = try {
            runCommand(command)
        } catch (e: Exception) {
            // A marker written before this stays: unknown, never repeated.
            trace("C failed: ${e.javaClass.simpleName}")
            CommandReport(reader.marker() != MarkerState.ABSENT, null, "jobError")
        }
        water.stopLogging(command.widgetId)
        rendered("C")
        val kept = if (report.markerWritten && !report.markerDeleted) " marker kept" else ""
        trace("C end: ${report.outcome?.wire ?: "refused"} (${report.reason})$kept")
        try {
            done(report)
        } catch (e: Exception) {
            trace("C report failed: ${e.javaClass.simpleName}")
        }
    }

    /** A refusal caused by an error (O1): "Couldn't log a glass · Open NextRep". */
    private fun refusedWithError(reason: String): CommandReport {
        water.notice = WaterNotice.FAILED
        return CommandReport.refused(reason)
    }

    /** The engine and its command host, starting the engine headless if needed. */
    private fun engineFor(): Pair<SnapshotSource, CommandHost>? {
        if (!env.ensureEngine(ENGINE_TIMEOUT_MS)) return null
        val engine = synchronized(lock) { source } ?: return null
        val host = engine as? CommandHost ?: return null
        return engine to host
    }

    private fun runCommand(command: WidgetCommand): CommandReport {
        // H10 (2): any marker, whatever its date, blocks the command (M7),
        // which recovers it and is refused.
        if (reader.marker() != MarkerState.ABSENT) {
            if (!mayRecover("C")) return CommandReport.refused("markerPresent")
            engineFor()?.let { (engine, host) ->
                when (host.awaitHost(HOST_TIMEOUT_MS)) {
                    HostStatus.READY ->
                        if (publishFromStorage(engine, forceRotate = true, tag = "C recovery")) finishRecovery(engine, "C")
                    HostStatus.NEEDS_UPDATE -> withdrawForUpdate()
                    HostStatus.UNAVAILABLE -> trace("C recovery: engine unavailable")
                }
            }
            return CommandReport.refused("markerPresent")
        }
        preflight(command)?.let { return it }

        val (engine, host) = engineFor() ?: return refusedWithError("engineUnavailable")
        when (host.awaitHost(HOST_TIMEOUT_MS)) {
            HostStatus.READY -> Unit
            HostStatus.NEEDS_UPDATE -> {
                withdrawForUpdate()
                return CommandReport.refused("needsUpdate")
            }
            HostStatus.UNAVAILABLE -> return refusedWithError("engineUnavailable")
        }
        // Starting the engine took time: check again immediately before the marker (H10).
        preflight(command)?.let { return it }

        // H10 (3): the marker consumes the token. Durable before BEGIN.
        val marker = StrictJson.write(
            // startedAt: Unix seconds (diagnostic only; never an expiry).
            linkedMapOf(
                "date" to command.date.toString(),
                "jobId" to env.newJobId(),
                "startedAt" to Math.floorDiv(env.nowMillis(), 1000L),
            ),
        ).toByteArray(Charsets.UTF_8)
        val written = store.writeMarker(marker)
        if (written != StoreResult.Done) {
            trace("C marker failed: ${(written as StoreResult.Failed).stage}")
            water.notice = WaterNotice.FAILED
            // Nothing began. A marker that exists but isn't proven durable
            // is recovered like any other.
            if (reader.marker() != MarkerState.ABSENT &&
                publishFromStorage(engine, forceRotate = true, tag = "C recovery")
            ) {
                finishRecovery(engine, "C")
            }
            return CommandReport.refused("markerWriteFailed")
        }
        trace("C marker written")
        // Every other instance shows today as uncertain from now on.
        rendered("C marker")

        // H10 (4): the transaction, in Dart. Awaited until established (M3).
        val reply = host.runCommand(command.toArgs(), softTimeoutMs) {
            trace("C soft deadline passed")
            water.stopLogging(command.widgetId)
            rendered("C soft")
        }
        val (outcome, reason, engineGone) = when (reply) {
            is CommandReply.Done -> Triple(reply.outcome, reply.reason, false)
            // Dart never ran it: nothing was written.
            CommandReply.NotReady -> Triple(CommandOutcome.FAILED_BEFORE_WRITE, "notReady", false)
            is CommandReply.Lost -> {
                // Without any reply the transaction may still be running (F3).
                if (reply.engineGone) quarantineRecovery("engine gone mid-command")
                Triple(CommandOutcome.UNKNOWN, reply.reason, true)
            }
        }
        trace("C transaction: ${outcome.wire} ($reason)")
        if (engineGone) {
            // The marker stays. After a reply Dart had ended the
            // transaction, and a later job recovers it; without one, only a
            // later process does (M5, F3).
            return CommandReport(true, outcome, reason)
        }

        // H10 (5): storage first (C2), with a new token; then the marker goes.
        val published = publishFromStorage(engine, forceRotate = true, tag = "C")
        val markerDeleted = published && store.deleteMarker() == StoreResult.Done
        if (published && !markerDeleted) trace("C marker not deleted")
        // H10 (6, 7): reminders (after a commit or an unknown outcome) and Today, in Dart.
        host.afterCommand(outcome.wire)
        when (outcome) {
            CommandOutcome.COMMITTED -> if (!published) water.notice = WaterNotice.LOGGED_NOT_REFRESHED
            CommandOutcome.FAILED_BEFORE_WRITE -> water.notice = WaterNotice.FAILED
            CommandOutcome.REFUSED, CommandOutcome.UNKNOWN -> Unit
        }
        return CommandReport(true, outcome, reason, published, markerDeleted)
    }

    /** H10 (2) after the marker check: none of these consumes the token. Null when the command may go on. */
    private fun preflight(command: WidgetCommand): CommandReport? {
        if (!env.isBound(command.widgetId)) return CommandReport.refused("widgetNotBound")
        val snapshot = (reader.read() as? SnapshotRead.Valid)?.snapshot
            ?: return CommandReport.refused("noSnapshot")
        if (snapshot.needsUpdate) return CommandReport.refused("needsUpdate")
        if (snapshot.renderToken != command.renderToken) {
            requestPublish("tokenNotCurrent")
            return CommandReport.refused("tokenNotCurrent")
        }
        // D1 (§ 6.4.1): a genuine render always carries date = generatedOn.
        if (command.date != snapshot.generatedOn) return CommandReport.refused("notGenerationDate")
        // The token names this render; its extras must be the render's.
        val water0 = snapshot.days.firstOrNull()?.water
        if (snapshot.sessionId != command.sessionId || water0 == null ||
            water0.value != command.value || (water0.stamp ?: -1L) != command.stamp
        ) {
            requestPublish("renderMismatch")
            return CommandReport.refused("renderMismatch")
        }
        return null
    }

    companion object {
        /** How long a publish job waits for the engine's snapshot. */
        const val BUILD_TIMEOUT_MS = 10_000L

        /** After this, the tapped instance leaves "Logging…" for the uncertain text; the job keeps waiting. */
        const val SOFT_TIMEOUT_MS = 4_000L

        /** Publish reasons meaning the user opened NextRep (Dart's `launch` and `resume`). */
        private val USER_OPENED = setOf("launch", "resume")

        /** Creating the engine on the main thread. */
        const val ENGINE_TIMEOUT_MS = 3_000L

        /** Dart's headless start reporting whether commands can run. */
        const val HOST_TIMEOUT_MS = 6_000L

        /** Commands waiting beyond this are dropped at receipt (H3). */
        const val MAX_QUEUED_COMMANDS = 8

        /**
         * Whether a new build keeps [previous]'s token: same session, same
         * generation date, same Water version of that date (value and
         * stamp), and a token to keep. Anything else rotates it (§ 5.2).
         */
        fun keepsToken(previous: ArcSnapshot?, next: ArcSnapshot): Boolean {
            if (previous == null || previous.needsUpdate) return false
            val token = previous.renderToken ?: return false
            if (!RenderTokens.PATTERN.matches(token)) return false
            fun version(s: ArcSnapshot) = s.days.firstOrNull()?.water?.let { it.value to it.stamp }
            return previous.sessionId == next.sessionId &&
                previous.generatedOn == next.generatedOn &&
                version(previous) == version(next)
        }

        /** [json] (a snapshot object) with [fields] set; null if it isn't one. */
        fun withFields(json: String, fields: Map<String, Any?>): ByteArray? {
            val root = try {
                StrictJson.parse(json)
            } catch (e: StrictJson.Malformed) {
                return null
            }
            @Suppress("UNCHECKED_CAST")
            val map = LinkedHashMap(root as? Map<String, Any?> ?: return null)
            map.putAll(fields)
            return StrictJson.write(map).toByteArray(Charsets.UTF_8)
        }
    }
}
