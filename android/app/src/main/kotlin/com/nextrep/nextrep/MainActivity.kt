package com.nextrep.nextrep

import android.content.Intent
import com.nextrep.nextrep.focusguard.FocusGuardChannel
import com.nextrep.nextrep.focusguard.FocusGuardNotifier
import com.nextrep.nextrep.settings.SystemSettingsChannel
import com.nextrep.nextrep.sound.CompletionSoundChannel
import com.nextrep.nextrep.widget.WidgetChannel
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var focusGuard: FocusGuardChannel? = null
    private var completionSounds: CompletionSoundChannel? = null
    private var systemSettings: SystemSettingsChannel? = null
    private var widgets: WidgetChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        focusGuard = FocusGuardChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        // Completion sounds (Phase 12G): a separate channel; Focus Guard's is
        // unchanged.
        completionSounds = CompletionSoundChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        // NextRep's own notification and app settings pages (Phase 13D, J3
        // and J4): a separate channel; the others are unchanged.
        systemSettings = SystemSettingsChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        // The Arc Progress widget's coordinator (Phase 13E2): a separate
        // channel; the others are unchanged.
        widgets = WidgetChannel(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        focusGuard?.dispose()
        focusGuard = null
        completionSounds?.dispose()
        completionSounds = null
        systemSettings?.dispose()
        systemSettings = null
        widgets?.dispose()
        widgets = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    // A tap on the Focus Guard nudge while NextRep is running. A tap that
    // launches the activity is picked up by Flutter at startup instead.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (FocusGuardNotifier.isNudgeTap(intent)) focusGuard?.nudgeTapped()
    }
}
