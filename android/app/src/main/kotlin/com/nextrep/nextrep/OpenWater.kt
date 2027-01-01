package com.nextrep.nextrep

import android.content.Intent

/**
 * "Open Water" on the NextRep Water widget (ANDROID_WIDGET_SPEC § 6,
 * Phase 13I-B): a request to open Today at its Water card. Navigation
 * only: it carries nothing, and nothing it leads to writes.
 *
 * MainActivity is exported (it is the launcher activity), so any app can
 * send this action to it, with any extras. The action's presence is all
 * that is read: extras, data and the caller are dropped ([plainLaunch]),
 * and the most a forged one can do is what the user can do by opening
 * NextRep.
 *
 * One request, one navigation. It is held in memory only and [take] hands
 * it out once. A tap is counted when the activity is first created for it
 * ([launchedBy]) or when a running activity receives it ([newIntentIs]);
 * never from a re-created activity (rotation, process death), whose saved
 * launch intent still says what it was first opened with, and never from
 * Recents. Repeated taps before Dart asks are one request.
 */
internal class OpenWater {
    private var pending = false

    fun request() {
        pending = true
    }

    /** Whether a tap is waiting; true once per request. */
    fun take(): Boolean = pending.also { pending = false }

    companion object {
        const val ACTION = "com.nextrep.nextrep.action.OPEN_WATER"

        /** Whether an activity being created was opened by a tap: a first creation, not a re-creation. */
        fun launchedBy(action: String?, flags: Int, recreated: Boolean): Boolean = !recreated && newIntentIs(action, flags)

        /** Whether an intent is a tap, and not that intent replayed from Recents. */
        fun newIntentIs(action: String?, flags: Int): Boolean =
            action == ACTION && flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0

        /**
         * What the rest of NextRep sees instead of an Open Water intent: a
         * new intent with only its target and flags. Flutter would
         * otherwise open the page named by a `route` extra or a data URI.
         */
        fun plainLaunch(intent: Intent): Intent =
            Intent(Intent.ACTION_MAIN).setComponent(intent.component).setFlags(intent.flags)
    }
}
