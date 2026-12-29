// Phase 13I-B (R-W6) on the iOS simulator: reminders are scheduled before
// obsolete ones are cancelled, so an old and a new plan are pending
// together for a moment. iOS keeps only 64 pending notifications per app
// and silently drops the rest. This runs the real scheduler and plugin
// against the real UNUserNotificationCenter, near that limit, and reads
// the inventory back by id and content after every call.
//
// Each reminder says in its body which plan and instant it is from,
// because iOS's pending list has no date.
//
// Run: flutter test integration_test/phase13i_reminder_capacity_test.dart -d <iOS simulator>
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:nextrep/data/local_notification_scheduler.dart';
import 'package:nextrep/domain/reminder/reminder_plan.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

const _iosLimit = 64;

/// The real iOS plugin; stops (as a killed process would) before a chosen
/// call, and reads the real inventory after each one.
final class _Ios extends IOSFlutterLocalNotificationsPlugin {
  int? killAfter;
  int most = 0;
  int least = 1 << 20;
  int calls = 0;

  void reset({int? kill}) {
    killAfter = kill;
    most = calls = 0;
    least = 1 << 20;
  }

  Future<void> _step(Future<void> Function() call) async {
    if (killAfter == calls) throw StateError('killed');
    calls++;
    await call();
    final n = (await pendingNotificationRequests()).length;
    if (n > most) most = n;
    if (n < least) least = n;
  }

  @override
  Future<void> zonedSchedule({
    required int id,
    String? title,
    String? body,
    required tz.TZDateTime scheduledDate,
    DarwinNotificationDetails? notificationDetails,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) => _step(
    () => super.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      notificationDetails: notificationDetails,
      payload: payload,
      matchDateTimeComponents: matchDateTimeComponents,
    ),
  );

  @override
  Future<void> cancel({required int id}) => _step(() => super.cancel(id: id));

  Future<Map<int, String>> inventory() async => {
    for (final r in await pendingNotificationRequests())
      r.id: '${r.title}|${r.body}|${r.payload}',
  };
}

/// The planner's ids: daily, reflection, and hydration in 5 slots a day.
final _ids = [
  for (var day = 0; day < 14; day++) 100 + day,
  for (var day = 0; day < 14; day++) 200 + day,
  for (var day = 0; day < 7; day++)
    for (var slot = 0; slot < 5; slot++) 300 + day * 10 + slot,
];

List<PlannedReminder> _plan(String name, {bool Function(int id)? where}) {
  final base = DateTime.now().toUtc().add(const Duration(days: 30));
  return [
    for (final (i, id) in _ids.indexed)
      if (where?.call(id) ?? true)
        PlannedReminder(
          id: id,
          kind: switch (id) {
            < 200 => ReminderKind.daily,
            < 300 => ReminderKind.reflection,
            _ => ReminderKind.hydration,
          },
          at: DateTime.utc(base.year, base.month, base.day, 6, i),
          title: '$name $id',
          body: '$name at $i',
        ),
  ];
}

Map<int, String> _expected(List<PlannedReminder> plan) => {
  for (final r in plan) r.id: '${r.title}|${r.body}|${r.payload}',
};

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  late _Ios ios;

  /// A new process: the scheduler knows nothing of what is pending.
  LocalNotificationScheduler process() =>
      LocalNotificationScheduler(FlutterLocalNotificationsPlugin());

  setUpAll(() async {
    expect(Platform.isIOS, isTrue, reason: 'iOS only');
    ios = _Ios();
    FlutterLocalNotificationsPlatform.instance = ios;
    await process().initialize(onTap: (_) {});
    await ios.requestPermissions(alert: true, provisional: true);
  });
  setUp(() async {
    await ios.cancelAllPendingNotifications();
    ios.reset();
    expect(await ios.inventory(), isEmpty);
  });
  tearDownAll(() => ios.cancelAllPendingNotifications());

  testWidgets('control: iOS really drops what passes 64 pending', (_) async {
    final all = _plan('extra');
    await process().schedule(all);
    for (var id = 900; id < 910; id++) {
      final r = all.first;
      await ios.zonedSchedule(
        id: id,
        title: 'over',
        body: '$id',
        scheduledDate: tz.TZDateTime.from(r.at, tz.UTC),
      );
    }
    expect(all.length + 10, greaterThan(_iosLimit));
    expect((await ios.inventory()).length, _iosLimit);
  });

  testWidgets('63 to 63, everything changed: exact, and never over 63', (
    _,
  ) async {
    await process().schedule(_plan('old'));
    expect(await ios.inventory(), _expected(_plan('old')));
    expect(ios.most, 63);
    ios.reset();
    await process().schedule(_plan('new'));
    expect(await ios.inventory(), _expected(_plan('new')));
    expect((ios.least, ios.most), (63, 63));
  });

  testWidgets('different ids: obsolete ones go, last; the union fits', (
    _,
  ) async {
    bool early(int id) => id < 330;
    bool late(int id) => id >= 200;
    await process().schedule(_plan('old', where: early));
    ios.reset();
    final next = _plan('new', where: late);
    await process().schedule(next);
    expect(await ios.inventory(), _expected(next));
    expect(ios.most, lessThanOrEqualTo(63));
    expect(ios.least, greaterThanOrEqualTo(_plan('old', where: early).length));
  });

  testWidgets('to an empty plan: nothing is left', (_) async {
    await process().schedule(_plan('old'));
    await process().schedule(const []);
    expect(await ios.inventory(), isEmpty);
  });

  for (final (name, where) in [
    ('same ids', null),
    ('fewer ids', (int id) => id < 300),
  ]) {
    for (final kill in [0, 1, 14, 27, 28, 31, 45, 62]) {
      testWidgets('killed after $kill calls, $name: old or new per id, never '
          'none, and the next launch is exact', (_) async {
        final old = _plan('old');
        final next = _plan('new', where: where);
        await process().schedule(old);
        ios.reset(kill: kill);
        await expectLater(
          process().schedule(next),
          kill < 63 ? throwsStateError : completes,
        );
        final left = await ios.inventory();
        final (o, n) = (_expected(old), _expected(next));
        expect(left, isNotEmpty);
        expect(left.length, lessThanOrEqualTo(63));
        for (final MapEntry(:key, :value) in left.entries) {
          expect(value, anyOf(o[key], n[key]));
        }
        expect(left.keys, containsAll(n.keys), reason: 'a planned id is held');
        ios.reset();
        await process().schedule(next);
        expect(await ios.inventory(), n);
        expect(ios.most, lessThanOrEqualTo(63));
      });
    }
  }
}
