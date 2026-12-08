import 'package:flutter/services.dart';

import '../core/errors/app_failure.dart';
import '../core/errors/error_reporter.dart';
import '../domain/settings/system_settings.dart';

/// The Android side (`SystemSettingsChannel.kt`). Created only on Android.
const _channel = MethodChannel('com.nextrep.nextrep/system_settings');

/// [SystemSettings] over the native channel. No method sends an argument:
/// the page and NextRep's package are fixed on the native side. A failure
/// (no such page, a platform error) reads as "didn't open" and is reported
/// without details; it never throws into the UI.
final class AndroidSystemSettings implements SystemSettings {
  const AndroidSystemSettings();

  @override
  bool get supported => true;

  @override
  Future<bool> openNotificationSettings() => _ask('openNotificationSettings');

  @override
  Future<bool> openAppSettings() => _ask('openAppSettings');

  /// Unknown (no answer, an error) reads as true: "may ask", which never
  /// promises a prompt and always names system settings.
  @override
  Future<bool> notificationPromptAvailable() =>
      _ask('notificationPromptAvailable', fallback: true);

  static Future<bool> _ask(String method, {bool fallback = false}) async {
    try {
      final answer = await _channel.invokeMethod<Object?>(method);
      return answer is bool ? answer : fallback;
    } on MissingPluginException {
      return fallback;
    } catch (error, stackTrace) {
      ErrorReporter.report(
        toAppFailure(error, stackTrace),
        context: 'system_settings',
      );
      return fallback;
    }
  }
}
