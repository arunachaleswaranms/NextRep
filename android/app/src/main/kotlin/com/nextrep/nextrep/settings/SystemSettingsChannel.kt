package com.nextrep.nextrep.settings

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Opens NextRep's own system settings pages (Phase 13D, J3 and J4) for
 * `lib/data/android_system_settings.dart`.
 *
 * Every method takes no argument: the action and the package are fixed
 * here ([SystemSettingsTargets]), so nothing the Flutter side sends can
 * choose another app, action or URI. Each call is a user's tap; it starts
 * one activity from the foreground activity, reads and stores nothing, and
 * answers whether a page opened. Nothing about the result is logged.
 */
class SystemSettingsChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, NAME)

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val sdk = Build.VERSION.SDK_INT
        val pkg = activity.packageName
        when (call.method) {
            "openNotificationSettings" ->
                result.success(openFirst(SystemSettingsTargets.notificationSettings(sdk, pkg)))
            "openAppSettings" ->
                result.success(openFirst(SystemSettingsTargets.appSettings(pkg)))
            "notificationPromptAvailable" ->
                result.success(SystemSettingsTargets.notificationPromptAvailable(sdk))
            else -> result.notImplemented()
        }
    }

    /** Starts the first target an activity handles; false if none does. */
    private fun openFirst(targets: List<SystemSettingsTargets.Target>): Boolean {
        for (target in targets) {
            val intent = Intent(target.action)
            target.data?.let { intent.data = Uri.parse(it) }
            for ((key, value) in target.extras) intent.putExtra(key, value)
            try {
                activity.startActivity(intent)
                return true
            } catch (e: ActivityNotFoundException) {
                // Try the next one.
            } catch (e: SecurityException) {
                // Try the next one.
            }
        }
        return false
    }

    /**
     * Releases this activity's resources. [clearHandler] is false when a
     * newer activity has already registered the channel's handler on the
     * shared engine (13E3, A2): clearing it would unregister that one.
     */
    fun dispose(clearHandler: Boolean = true) {
        if (clearHandler) channel.setMethodCallHandler(null)
    }

    companion object {
        const val NAME = "com.nextrep.nextrep/system_settings"
    }
}
