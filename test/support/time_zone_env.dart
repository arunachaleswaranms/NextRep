// Phase 13H H3: switches the process's time zone the way the C library
// sees it (its `TZ`, read before the device's zone), for the 13H-TZ-1
// tests on the hosts and on the Android emulators. No refresh is made
// here: the app's clock must take the change up itself.
import 'dart:ffi';

final _libc = DynamicLibrary.process();
final _setenv = _libc
    .lookupFunction<
      Int32 Function(Pointer<Uint8>, Pointer<Uint8>, Int32),
      int Function(Pointer<Uint8>, Pointer<Uint8>, int)
    >('setenv');
final _unsetenv = _libc
    .lookupFunction<
      Int32 Function(Pointer<Uint8>),
      int Function(Pointer<Uint8>)
    >('unsetenv');
final _getenv = _libc
    .lookupFunction<
      Pointer<Uint8> Function(Pointer<Uint8>),
      Pointer<Uint8> Function(Pointer<Uint8>)
    >('getenv');
final _malloc = _libc
    .lookupFunction<
      Pointer<Uint8> Function(IntPtr),
      Pointer<Uint8> Function(int)
    >('malloc');
final _free = _libc
    .lookupFunction<
      Void Function(Pointer<Uint8>),
      void Function(Pointer<Uint8>)
    >('free');
final _tzset = _libc.lookupFunction<Void Function(), void Function()>('tzset');

/// A C string the caller frees.
Pointer<Uint8> _c(String value) {
  final units = value.codeUnits;
  final p = _malloc(units.length + 1);
  for (var i = 0; i < units.length; i++) {
    p[i] = units[i];
  }
  p[units.length] = 0;
  return p;
}

/// The process's `TZ`, or null when it has none.
String? processTimeZone() {
  final name = _c('TZ');
  final value = _getenv(name);
  _free(name);
  if (value == nullptr) return null;
  final units = <int>[];
  for (var i = 0; value[i] != 0; i++) {
    units.add(value[i]);
  }
  return String.fromCharCodes(units);
}

/// The zone changes to [zone], with no refresh.
void switchTimeZone(String zone) {
  final name = _c('TZ');
  final value = _c(zone);
  _setenv(name, value, 1);
  _free(name);
  _free(value);
}

/// Puts the process's `TZ` back to [zone] (none: the device's zone) and
/// lets the C library re-read it, for whatever runs next.
void restoreTimeZone(String? zone) {
  final name = _c('TZ');
  if (zone == null) {
    _unsetenv(name);
  } else {
    final value = _c(zone);
    _setenv(name, value, 1);
    _free(value);
  }
  _free(name);
  _tzset();
}

/// Sets the zone to [zone] and makes the C library read it now: the
/// starting state of a test, before the change under test.
void startInTimeZone(String zone) {
  switchTimeZone(zone);
  _tzset();
}
