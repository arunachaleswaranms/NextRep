package com.nextrep.nextrep

import android.content.Context
import android.content.Intent
import com.nextrep.nextrep.focusguard.FocusGuardChannel
import com.nextrep.nextrep.focusguard.FocusGuardNotifier
import com.nextrep.nextrep.settings.SystemSettingsChannel
import com.nextrep.nextrep.sound.CompletionSoundChannel
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var focusGuard: FocusGuardChannel? = null
    private var completionSounds: CompletionSoundChannel? = null
    private var systemSettings: SystemSettingsChannel? = null

    /**
     * The process's one engine (A2, [NextRepEngine]): the one a widget
     * command started headless, or a new one whose Dart FlutterActivity
     * starts as before. Plugins are registered once, by the engine.
     */
    override fun provideFlutterEngine(context: Context): FlutterEngine =
        NextRepEngine.obtainForActivity(context)

    /** The engine outlives the activity: a widget command may be using it. */
    override fun shouldDestroyEngineWithHost(): Boolean = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Activity-scoped channels: they need this activity, and go with it.
        focusGuard = FocusGuardChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        // Completion sounds (Phase 12G): a separate channel; Focus Guard's is
        // unchanged.
        completionSounds = CompletionSoundChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        // NextRep's own notification and app settings pages (Phase 13D, J3
        // and J4): a separate channel; the others are unchanged.
        systemSettings = SystemSettingsChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        // The widgets' channel (13E2, 13E3) belongs to the engine, not to
        // this activity: a command keeps running when the activity goes.
        generation = ++latestGeneration
        NextRepEngine.activityAttached()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        // A new task's activity can attach before this one goes (13E3, A2):
        // its handlers then own the channel names, and stay.
        val owner = generation == latestGeneration
        focusGuard?.dispose(clearHandler = owner)
        focusGuard = null
        completionSounds?.dispose(clearHandler = owner)
        completionSounds = null
        systemSettings?.dispose(clearHandler = owner)
        systemSettings = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onDestroy() {
        // A configuration change re-attaches the same UI; anything else is
        // a new launch next time, as when each activity had its own engine.
        NextRepEngine.activityDestroyed(changingConfigurations = isChangingConfigurations)
        super.onDestroy()
    }

    // A tap on the Focus Guard nudge while NextRep is running. A tap that
    // launches the activity is picked up by Flutter at startup instead.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (FocusGuardNotifier.isNudgeTap(intent)) focusGuard?.nudgeTapped()
    }

    /** This activity's attachment number; the newest one owns the channel handlers. */
    private var generation = 0

    private companion object {
        /** The newest attachment's number (main thread only); no activity is referenced. */
        var latestGeneration = 0
    }
}
