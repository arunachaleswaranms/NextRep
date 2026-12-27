import 'local_date.dart';
import 'local_time_zone.dart';

/// Source of the current time.
///
/// Inject a [Clock] instead of calling `DateTime.now()` so that day
/// calculations and timestamps are deterministic under test.
abstract interface class Clock {
  /// The current local date and time.
  DateTime now();
}

final class SystemClock implements Clock {
  const SystemClock();

  /// The device's current time, in its current time zone: the zone is
  /// re-read first, so a zone change made while NextRep runs is followed
  /// at once (13H-TZ-1; see [LocalTimeZone]).
  @override
  DateTime now() {
    LocalTimeZone.refresh();
    return DateTime.now();
  }
}

extension ClockToday on Clock {
  /// The user's current local calendar date.
  LocalDate today() => LocalDate.fromDateTime(now());
}
