package com.nextrep.nextrep.widget

/** How a command's transaction ended, as Dart established it (ANDROID_WIDGET_SPEC § 6.6, H11). */
internal enum class CommandOutcome(val wire: String) {
    /** One glass committed. */
    COMMITTED("committed"),

    /** Refused inside the service before any write (a rule, the render version, the goal). */
    REFUSED("refused"),

    /** An error established as happening before the transaction's first write. */
    FAILED_BEFORE_WRITE("failedBeforeWrite"),

    /** Anything else: a write may have been issued. */
    UNKNOWN("unknown"),
}

/** Dart's reply to `runCommand`. */
internal sealed class CommandReply {
    data class Done(val outcome: CommandOutcome, val reason: String) : CommandReply()

    /** Dart never ran the command: no container (H9 kept the database closed) or no handler. */
    object NotReady : CommandReply()

    /** No usable reply after Dart may have run it (the engine went away, an unexplained error): unknown. */
    data class Lost(val reason: String) : CommandReply()
}

/**
 * The engine side of a command job (13E3), on the engine-scoped
 * [WidgetChannel]. Every call blocks the **coordinator's** thread, never
 * the main thread.
 */
internal interface CommandHost {
    /** Whether commands can run: Dart's `hostReady`, waited for up to [timeoutMs]. */
    fun awaitHost(timeoutMs: Long): HostStatus

    /**
     * Runs one command in Dart. Waits [softTimeoutMs], calls
     * [onSoftTimeout] once, then waits for the reply without a limit (or
     * until the engine goes away).
     */
    fun runCommand(args: Map<String, Any>, softTimeoutMs: Long, onSoftTimeout: () -> Unit): CommandReply

    /** H10 steps 6–7 in Dart (reminder reconcile, Today's re-read): best effort, not awaited. */
    fun afterCommand(outcome: String)
}
