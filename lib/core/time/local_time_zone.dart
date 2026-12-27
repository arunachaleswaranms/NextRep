import 'dart:ffi';

/// Makes the C library take up a device time-zone change before the next
/// local-time conversion (Phase 13H H3, finding 13H-TZ-1).
///
/// Dart's local time (`DateTime.now()`, a local `DateTime(…)`, a date's
/// fields) comes from the C library's `localtime_r`. On Android 7.0 and
/// 7.1 (API 24 and 25) bionic's `localtime_r` loads the device's zone once
/// per process and never again, so after the zone changed (the user in
/// Settings, or the network while travelling) a running NextRep went on
/// computing today's date in the old zone until the process restarted,
/// and dated writes by it. Java's `TimeZone` follows at once, and Android
/// 8.0+ re-reads the zone inside `localtime_r` itself.
///
/// POSIX `tzset()` re-reads the zone: the device's current zone, from the
/// same system property the platform sets, with that zone's own rules
/// (offsets, daylight saving) for whatever instant is converted next. No
/// offset is cached or computed here, and nothing is stored. When the zone
/// is unchanged it costs one property read. It is called before each read
/// of the app's clock ([SystemClock.now]), so a date and the instant it
/// came from are always converted with one zone.
///
/// `tzset` is part of the C library on every platform NextRep runs on. If
/// it couldn't be found, local time would simply behave as before this
/// correction (correct on Android 8.0+ and iOS; on Android 7 the zone the
/// process started with), which [refresh] cannot detect or improve on.
abstract final class LocalTimeZone {
  static final void Function()? _tzset = lookUp(_processTzset);

  /// Re-reads the device's time zone, if the C library offers `tzset`.
  static void refresh() => _tzset?.call();

  /// Whether `tzset` was found (false only if this correction is inactive).
  static bool get isAvailable => _tzset != null;

  static void Function() _processTzset() => DynamicLibrary.process()
      .lookupFunction<Void Function(), void Function()>('tzset');

  /// [find]'s `tzset`, or null if it can't be found. Public for tests.
  static void Function()? lookUp(void Function() Function() find) {
    try {
      return find();
    } on ArgumentError {
      // Symbol not found.
      return null;
    } on UnsupportedError {
      // No dynamic library lookups here.
      return null;
    }
  }
}
