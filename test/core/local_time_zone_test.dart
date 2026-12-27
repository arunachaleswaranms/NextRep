// Phase 13H H3 (finding 13H-TZ-1): the app's clock follows a device
// time-zone change made while the process runs.
//
// The process's own `TZ` is switched through the C library (`setenv`):
// the C library reads it before the device's zone. These host tests pin
// the contract: the offset and today's date follow each change (UTC,
// positive, negative, half-hour, daylight saving, back and forth), for
// fixed instants, with each zone's own rules, never moving the instant or
// a date already read; and a missing `tzset` is harmless.
//
// They cannot show the defect itself: the test hosts' C libraries (macOS,
// and glibc 2.41 as on the CI host) re-read `TZ` inside `localtime_r`, so
// the clock before the correction passes them too. Android 7's bionic
// does not; integration_test/phase13h_time_zone_test.dart runs the same
// switches on the API 24 / 25 emulators, where it fails without the
// correction.
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/core/time/clock.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/core/time/local_time_zone.dart';

import '../support/time_zone_env.dart';

void _zone(String zone) => switchTimeZone(zone);

const _clock = SystemClock();

int _offsetMinutes() => _clock.now().timeZoneOffset.inMinutes;

/// The local date of the UTC instant [utc] in the current zone, after a
/// clock read (which re-reads the zone).
LocalDate _dateOf(DateTime utc) {
  _clock.now();
  return LocalDate.fromDateTime(utc.toLocal());
}

void main() {
  late final String? original;

  setUpAll(() => original = processTimeZone());

  tearDownAll(() => restoreTimeZone(original));

  test('tzset is found on this platform, so the correction is active', () {
    expect(LocalTimeZone.isAvailable, isTrue);
  });

  test('a lookup that finds no tzset leaves the clock as it was (no throw, '
      'no other zone source)', () {
    expect(
      LocalTimeZone.lookUp(() => throw ArgumentError('no symbol')),
      isNull,
    );
    expect(
      LocalTimeZone.lookUp(() => throw UnsupportedError('no lookups')),
      isNull,
    );
    var called = 0;
    expect(
      LocalTimeZone.lookUp(
        () =>
            () => called++,
      ),
      isNotNull,
    );
    // A failure other than "not found" is not hidden.
    expect(
      () => LocalTimeZone.lookUp(() => throw StateError('other')),
      throwsStateError,
    );
  });

  group('SystemClock follows a zone change while the process runs '
      '(13H-TZ-1)', () {
    setUp(() => startInTimeZone('Asia/Kolkata'));

    test('the offset follows each change: UTC, positive, negative, '
        'half-hour, daylight saving, back again', () {
      expect(_offsetMinutes(), 330, reason: 'Asia/Kolkata, +05:30');
      final steps = <(String, Set<int>)>[
        ('Pacific/Honolulu', {-600}),
        ('Asia/Kolkata', {330}),
        ('UTC', {0}),
        ('America/New_York', {-300, -240}),
        ('Australia/Sydney', {600, 660}),
        ('Asia/Colombo', {330}),
        ('Europe/London', {0, 60}),
        ('Asia/Kathmandu', {345}),
        ('Asia/Kolkata', {330}),
      ];
      for (final (zone, offsets) in steps) {
        _zone(zone);
        expect(offsets, contains(_offsetMinutes()), reason: zone);
      }
    });

    test("today's date moves back and forward with the zone, for a fixed "
        'instant (2026-12-27 20:00 UTC)', () {
      final instant = DateTime.utc(2026, 12, 27, 20);
      final cases = [
        // (zone, local date of the instant)
        ('Asia/Kolkata', LocalDate(2026, 12, 28)), // 01:30, next day
        ('Pacific/Honolulu', LocalDate(2026, 12, 27)), // 10:00, back
        ('Australia/Sydney', LocalDate(2026, 12, 28)), // 07:00 AEDT, forward
        ('America/New_York', LocalDate(2026, 12, 27)), // 15:00 EST, back
        ('UTC', LocalDate(2026, 12, 27)), // 20:00, same date
        ('Asia/Kolkata', LocalDate(2026, 12, 28)), // forward again
      ];
      for (final (zone, date) in cases) {
        _zone(zone);
        expect(_dateOf(instant), date, reason: zone);
      }
    });

    test('a change within one date keeps the date and moves the hour', () {
      // Each reading's fields are taken at once: a local DateTime works its
      // fields out from the zone current when they are first read.
      final instant = DateTime.utc(2026, 12, 27, 12);
      (LocalDate, int) reading() {
        _clock.now();
        final local = instant.toLocal();
        return (LocalDate.fromDateTime(local), local.hour);
      }

      _zone('UTC');
      final utc = reading();
      _zone('America/New_York');
      final newYork = reading();
      expect(utc, (LocalDate(2026, 12, 27), 12));
      expect(newYork, (LocalDate(2026, 12, 27), 7));
    });

    test("each zone's own daylight-saving rules apply to the instant "
        'converted, not one offset for the year', () {
      _zone('America/New_York');
      _clock.now();
      expect(DateTime.utc(2026, 7, 1, 12).toLocal().timeZoneOffset.inHours, -4);
      expect(
        DateTime.utc(2026, 12, 1, 12).toLocal().timeZoneOffset.inHours,
        -5,
      );
      // The spring-forward day: 06:59 UTC is 01:59 EST, 07:00 UTC 03:00 EDT.
      expect(DateTime.utc(2026, 3, 8, 6, 59).toLocal().hour, 1);
      expect(DateTime.utc(2026, 3, 8, 7).toLocal().hour, 3);
      _zone('Australia/Sydney');
      _clock.now();
      expect(DateTime.utc(2026, 7, 1, 12).toLocal().timeZoneOffset.inHours, 10);
      expect(
        DateTime.utc(2026, 12, 1, 12).toLocal().timeZoneOffset.inHours,
        11,
      );
    });

    test('a date already read keeps its value (a change never rewrites a '
        'past reading or record)', () {
      final instant = DateTime.utc(2026, 12, 27, 20);
      final kolkata = _dateOf(instant);
      _zone('Pacific/Honolulu');
      final honolulu = _dateOf(instant);
      expect(kolkata, LocalDate(2026, 12, 28));
      expect(honolulu, LocalDate(2026, 12, 27));
      expect(kolkata, LocalDate(2026, 12, 28), reason: 'unchanged');
    });

    test('the instant itself never moves with the zone', () {
      final before = _clock.now().toUtc();
      _zone('Pacific/Honolulu');
      final after = _clock.now().toUtc();
      expect(after.difference(before).inSeconds.abs(), lessThan(5));
    });
  });
}
