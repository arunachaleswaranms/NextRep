package com.nextrep.nextrep.settings

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Phase 13D, J3 and J4: the exact settings pages per Android version. The
 * action strings are Android's documented constants, written out so a
 * change to the mapping can't pass unnoticed.
 */
class SystemSettingsTargetsTest {
    private val pkg = "com.nextrep.nextrep"
    private val appNotifications = "android.settings.APP_NOTIFICATION_SETTINGS"
    private val appPackageExtra = "android.provider.extra.APP_PACKAGE"
    private val appDetails = "android.settings.APPLICATION_DETAILS_SETTINGS"

    @Test
    fun notificationSettingsOnApi26AndLaterNamesNextRepThenFallsBackToItsDetails() {
        for (sdk in listOf(26, 28, 31, 33, 34, 35, 36)) {
            val targets = SystemSettingsTargets.notificationSettings(sdk, pkg)
            assertEquals("API $sdk", 2, targets.size)
            assertEquals(appNotifications, targets[0].action)
            assertEquals(null, targets[0].data)
            assertEquals(mapOf(appPackageExtra to pkg), targets[0].extras)
            assertEquals(appDetails, targets[1].action)
            assertEquals("package:$pkg", targets[1].data)
            assertTrue(targets[1].extras.isEmpty())
        }
    }

    @Test
    fun notificationSettingsOnApi24And25OpensNextRepsDetails() {
        for (sdk in listOf(24, 25)) {
            val targets = SystemSettingsTargets.notificationSettings(sdk, pkg)
            assertEquals("API $sdk", listOf(SystemSettingsTargets.Target(appDetails, "package:$pkg")), targets)
        }
    }

    @Test
    fun appSettingsIsOnlyNextRepsDetailsPageOnEveryVersion() {
        assertEquals(
            listOf(SystemSettingsTargets.Target(appDetails, "package:$pkg")),
            SystemSettingsTargets.appSettings(pkg),
        )
    }

    @Test
    fun everyTargetIsAFixedSettingsActionForTheGivenPackageOnly() {
        val all = (24..36).flatMap { SystemSettingsTargets.notificationSettings(it, pkg) } +
            SystemSettingsTargets.appSettings(pkg)
        for (target in all) {
            assertTrue(target.action, target.action in setOf(appNotifications, appDetails))
            // No battery-optimisation request or OEM page, ever.
            assertFalse(target.action.contains("BATTERY"))
            assertFalse(target.action.contains("IGNORE"))
            target.data?.let { assertEquals("package:$pkg", it) }
            target.extras.values.forEach { assertEquals(pkg, it) }
        }
    }

    @Test
    fun theTargetsFollowThePackageTheyAreGiven() {
        val other = "com.nextrep.nextrep.qualification"
        assertEquals("package:$other", SystemSettingsTargets.appSettings(other)[0].data)
        assertEquals(other, SystemSettingsTargets.notificationSettings(36, other)[0].extras[appPackageExtra])
    }

    @Test
    fun aNotificationPromptExistsOnlyFromAndroid13() {
        for (sdk in 24..32) assertFalse("API $sdk", SystemSettingsTargets.notificationPromptAvailable(sdk))
        for (sdk in 33..36) assertTrue("API $sdk", SystemSettingsTargets.notificationPromptAvailable(sdk))
    }
}
