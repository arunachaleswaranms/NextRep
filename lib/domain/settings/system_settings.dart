/// NextRep's own pages in the operating system's settings (Phase 13D,
/// PHASE_13A.md § J, J3 and J4).
///
/// Each method is called only from the user's tap. It opens a page and
/// answers whether one opened; it never changes a setting, never asks to be
/// exempted from battery limits and never proves that anything was allowed:
/// callers re-read the real state when the user comes back.
abstract interface class SystemSettings {
  /// Whether this platform can open NextRep's settings pages at all.
  bool get supported;

  /// NextRep's notification settings (Android 8.0+), or its app details
  /// page on Android 7.x. False when no page could be opened.
  Future<bool> openNotificationSettings();

  /// NextRep's app details page, where battery and background use can be
  /// checked. False when it couldn't be opened.
  Future<bool> openAppSettings();

  /// Whether the platform can still show a notification permission prompt
  /// for a reminder being turned on: false where notifications are turned
  /// on only in system settings (Android 7–12). Android doesn't say whether
  /// it will actually show the prompt (it stops after repeated denials, and
  /// a refusal in an earlier app session isn't known here), so true means
  /// "may ask", never "will ask". Callers treat an unknown answer as true,
  /// whose wording promises nothing (Phase 13D, F1).
  Future<bool> notificationPromptAvailable();
}

/// No settings pages to open: iOS, desktop and tests by default.
final class UnsupportedSystemSettings implements SystemSettings {
  const UnsupportedSystemSettings();

  @override
  bool get supported => false;

  @override
  Future<bool> openNotificationSettings() async => false;

  @override
  Future<bool> openAppSettings() async => false;

  /// iOS asks for notifications from the app, once.
  @override
  Future<bool> notificationPromptAvailable() async => true;
}
