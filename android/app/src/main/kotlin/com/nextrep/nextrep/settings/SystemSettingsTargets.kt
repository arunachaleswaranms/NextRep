package com.nextrep.nextrep.settings

import android.provider.Settings

/**
 * Which system settings page opens for each of NextRep's settings actions
 * (Phase 13D, PHASE_13A.md § J, J3 and J4). Pure data, so the choice per
 * Android version is tested on the JVM without a device.
 *
 * Only fixed, documented `android.settings.*` actions, always aimed at
 * NextRep's own package (never a package, action or URI from the caller).
 * Opening a page grants nothing: the app re-reads the real state when the
 * user comes back.
 */
object SystemSettingsTargets {
    /** One intent to try: [action], an optional data URI and string extras. */
    data class Target(
        val action: String,
        val data: String? = null,
        val extras: Map<String, String> = emptyMap(),
    )

    /** Android 8.0, where the per-app notification settings page appeared. */
    const val NOTIFICATION_SETTINGS_MIN_SDK = 26

    /** Android 13, where notifications became a runtime permission prompt. */
    const val NOTIFICATION_PROMPT_MIN_SDK = 33

    /**
     * J3: NextRep's notification settings on Android 8.0+ (API 26+), with
     * the app's details page as the fallback if no activity handles it.
     * On Android 7.x (API 24–25) the app's details page, which holds its
     * notification switch there.
     */
    fun notificationSettings(sdkInt: Int, packageName: String): List<Target> =
        if (sdkInt >= NOTIFICATION_SETTINGS_MIN_SDK) {
            listOf(
                Target(
                    action = Settings.ACTION_APP_NOTIFICATION_SETTINGS,
                    extras = mapOf(Settings.EXTRA_APP_PACKAGE to packageName),
                ),
                appDetails(packageName),
            )
        } else {
            listOf(appDetails(packageName))
        }

    /**
     * J4: NextRep's app details page, where the user can see its battery and
     * background-use settings. Never a battery-optimisation request, never
     * an OEM-specific page.
     */
    fun appSettings(packageName: String): List<Target> = listOf(appDetails(packageName))

    /**
     * Whether Android can show a notification permission prompt at all
     * (Android 13+). Below it, notifications turned off can only be turned
     * back on in system settings.
     */
    fun notificationPromptAvailable(sdkInt: Int): Boolean = sdkInt >= NOTIFICATION_PROMPT_MIN_SDK

    private fun appDetails(packageName: String) = Target(
        action = Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
        data = "package:$packageName",
    )
}
