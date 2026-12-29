import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/core/time/local_time_zone.dart';
import 'package:nextrep/data/local_notification_scheduler.dart';
import 'package:nextrep/domain/habit/habit_edit.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/domain/reminder/hydration_planner.dart';
import 'package:nextrep/domain/reminder/reminder_plan.dart';
import 'package:nextrep/domain/reminder/reminder_preferences.dart';
import 'package:nextrep/domain/reminder/reminder_service.dart';

import '../support/fakes.dart';
import '../support/pause_support.dart';
import '../support/restart_support.dart';
import '../support/time_zone_env.dart';

/// Phase 13I-B (R-W6): reminders are scheduled before obsolete ones are
/// cancelled, so a process killed part way never leaves an interval in
/// which nothing is pending. The real [LocalNotificationScheduler] and
/// plugin Dart code run over a fake of the plugin's native side.
///
/// For every change that moves the plan, three questions: is the result
/// exactly the plan (warm and cold); what is pending after a kill at
/// **every** call, by identity and instant and not only by count; and does
/// the next launch put it right. An interrupted change is a mix of the old
/// and the new plan, not a correct plan: what it can repeat or miss is
/// measured here and bounded, not denied.
const _channel = MethodChannel('dexterous.com/flutter/local_notifications');

/// iOS keeps at most this many pending notifications per app.
const _iosLimit = 64;

typedef _Pending = ({String title, String body, String payload, DateTime at});

final class _Plugin {
  _Plugin() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, _handle);
  }

  Map<int, _Pending> pending = {};
  final calls = <String>[];

  /// Notifications shown, by (tag, id).
  final shown = <({String? tag, int id})>{};
  var mostPending = 0;

  /// The process dies after this many more schedule or cancel calls.
  int? killAfter;
  bool _dead = false;

  /// The next call of this method fails, once.
  String? failNext;

  void newProcess() {
    killAfter = null;
    _dead = false;
    calls.clear();
  }

  List<String> get mutations => [
    for (final call in calls)
      if (call.startsWith('zonedSchedule ') ||
          call.startsWith('cancel ') ||
          call.startsWith('cancelAll'))
        call,
  ];

  void _mutating() {
    if (killAfter case final left?) {
      if (left == 0) _dead = true;
      killAfter = left - 1;
    }
    if (_dead) throw PlatformException(code: 'killed');
  }

  Future<Object?> _handle(MethodCall call) async {
    final args = call.arguments;
    final id = args is Map ? args['id'] as int? : null;
    calls.add(id == null ? call.method : '${call.method} $id');
    if (_dead) throw PlatformException(code: 'killed');
    if (failNext == call.method) {
      failNext = null;
      throw PlatformException(code: 'error');
    }
    switch (call.method) {
      case 'initialize':
        return true;
      case 'getNotificationAppLaunchDetails':
        return null;
      case 'zonedSchedule':
        _mutating();
        pending[id!] = (
          title: args['title'] as String,
          body: args['body'] as String,
          payload: args['payload'] as String,
          at: DateTime.parse(args['scheduledDateTimeISO8601'] as String),
        );
        if (pending.length > mostPending) mostPending = pending.length;
        return null;
      case 'cancel':
        _mutating();
        pending.remove(id);
        // iOS passes the id alone and removes a delivered one too.
        shown.remove((
          tag: args is Map ? args['tag'] as String? : null,
          id: id!,
        ));
        return null;
      case 'cancelAllPendingNotifications':
        _mutating();
        pending.clear();
        return null;
      case 'pendingNotificationRequests':
        return [
          for (final MapEntry(:key, :value) in pending.entries)
            {
              'id': key,
              'title': value.title,
              'body': value.body,
              'payload': value.payload,
            },
        ];
    }
    throw MissingPluginException(call.method);
  }
}

Map<int, _Pending> _inventory(List<PlannedReminder> plan) => {
  for (final r in plan)
    r.id: (title: r.title, body: r.body, payload: r.payload, at: r.at.toUtc()),
};

/// One change that moves the reminder plan.
typedef _Change = ({
  String name,

  /// Before the first reconciliation.
  Future<void> Function(TestApp app)? before,
  Future<void> Function(TestApp app) change,

  /// Whether the new plan is empty (nothing may be left).
  bool empty,
});

/// Most of a kind that a kill part way can leave pending twice for one
/// instant, or missing though planned, over every kill point.
typedef _Mix = ({int repeated, int missing, int obsolete});

/// The most instants a kill can leave pending under two ids (every other
/// change: none). The ids follow the day offset, so only a moved date can;
/// the worst is the Arc's end, where the plan also shrinks: until the old
/// ids are cancelled, all of the last two days' reminders are held twice.
const _repeats = {
  'the next day': 5,
  'the next week': 7,
  'the day clocks change (summer time)': 5,
  'the last days of the Arc': 14,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Far enough ahead that the plugin (which refuses the past by the real
  // clock) takes every date; a Monday, before Berlin's change to summer
  // time on the last Sunday of March.
  final year = DateTime.now().year + 2;
  final lastSundayOfMarch = [
    for (var d = 31; d > 24; d--)
      if (DateTime(year, 3, d).weekday == DateTime.sunday) d,
  ].single;
  final day1 = LocalDate(year, 3, lastSundayOfMarch).addDays(-13);
  // Day 6, a Saturday: Day 14 is the Sunday clocks change.
  final today = day1.addDays(5);

  late _Plugin plugin;
  late TestApp app;
  late LocalNotificationScheduler scheduler;
  late String? zone;

  void newProcess() {
    plugin.newProcess();
    scheduler = LocalNotificationScheduler(FlutterLocalNotificationsPlugin());
  }

  Future<List<PlannedReminder>> planned() => app.reminders.reconcile();

  /// What ReminderService does with a plan.
  Future<void> apply(List<PlannedReminder> plan) =>
      plan.isEmpty ? scheduler.cancelAll() : scheduler.schedule(plan);

  Future<void> prefs(
    ReminderPreferences Function(ReminderPreferences p) change,
  ) async => app.reminderStore.save(
    change(await app.reminderStore.load()),
    at: app.clock.now(),
  );

  Future<void> water(TestApp app, int times, [HabitAction? action]) async {
    for (var i = 0; i < times; i++) {
      await app.tracking.perform(
        habitId: builtInWaterHabitId,
        action: action ?? HabitAction.increment,
        date: app.clock.today(),
      );
    }
  }

  Future<int> activeId(TestApp app) async =>
      (await app.sessions.currentSession())!.id;

  void moveTo(TestApp app, LocalDate date, {int hour = 7}) =>
      app.clock.current = DateTime(date.year, date.month, date.day, hour);

  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    zone = processTimeZone();
    startInTimeZone('Europe/Berlin');
    plugin = _Plugin();
    final db = memoryDatabase();
    addTearDown(db.close);
    app = TestApp(db, FakeClock(DateTime(year)));
    await startRolling(app, day1);
    moveTo(app, today);
    await prefs(
      (p) => p.copyWith(
        dailyEnabled: true,
        reflectionEnabled: true,
        hydrationEnabled: true,
        hydrationMode: HydrationMode.supportive,
      ),
    );
    newProcess();
  });

  tearDown(() {
    restoreTimeZone(zone);
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  Future<void> zoneTo(TestApp app, String name) async {
    final instant = app.clock.now().microsecondsSinceEpoch;
    switchTimeZone(name);
    LocalTimeZone.refresh();
    app.clock.current = DateTime.fromMicrosecondsSinceEpoch(instant);
  }

  Future<void> restoreOther(TestApp app) async {
    final other = TestApp(memoryDatabase(), FakeClock(DateTime(year)));
    addTearDown(other.db.close);
    await startRolling(other, day1.addDays(4));
    moveTo(other, today);
    await other.reminderStore.save(
      (await app.reminderStore.load()).copyWith(
        dailyTime: const ReminderTime(6, 40),
      ),
      at: other.clock.now(),
    );
    final backup = await app.backup.inspect(
      (await other.backup.export()).bytes,
    );
    await app.backup.restore(backup);
  }

  final changes = <_Change>[
    (name: 'nothing', before: null, change: (_) async {}, empty: false),
    (
      name: 'daily off',
      before: null,
      change: (_) => prefs((p) => p.copyWith(dailyEnabled: false)),
      empty: false,
    ),
    (
      name: 'reflection off',
      before: null,
      change: (_) => prefs((p) => p.copyWith(reflectionEnabled: false)),
      empty: false,
    ),
    (
      name: 'hydration off',
      before: null,
      change: (_) => prefs((p) => p.copyWith(hydrationEnabled: false)),
      empty: false,
    ),
    (
      name: 'every reminder off',
      before: null,
      change: (_) => prefs(
        (p) => p.copyWith(
          dailyEnabled: false,
          reflectionEnabled: false,
          hydrationEnabled: false,
        ),
      ),
      empty: true,
    ),
    (
      name: 'every reminder on again',
      before: (_) => prefs(
        (p) => p.copyWith(
          dailyEnabled: false,
          reflectionEnabled: false,
          hydrationEnabled: false,
        ),
      ),
      change: (_) => prefs(
        (p) => p.copyWith(
          dailyEnabled: true,
          reflectionEnabled: true,
          hydrationEnabled: true,
        ),
      ),
      empty: false,
    ),
    (
      name: 'the daily time',
      before: null,
      change: (_) =>
          prefs((p) => p.copyWith(dailyTime: const ReminderTime(12, 15))),
      empty: false,
    ),
    (
      name: 'the reflection time',
      before: null,
      change: (_) =>
          prefs((p) => p.copyWith(reflectionTime: const ReminderTime(20, 5))),
      empty: false,
    ),
    (
      name: 'the active hours',
      before: null,
      change: (_) => prefs(
        (p) => p.copyWith(
          hydrationWindow: HydrationWindow(
            const ReminderTime(10, 0),
            const ReminderTime(19, 0),
          ),
        ),
      ),
      empty: false,
    ),
    (
      name: 'the Water goal reached',
      before: null,
      change: (app) => water(app, 8),
      empty: false,
    ),
    (
      name: 'Water undone below its goal',
      before: (app) => water(app, 8),
      change: (app) => water(app, 8, HabitAction.decrement),
      empty: false,
    ),
    (
      name: 'Water disabled',
      before: null,
      change: (app) => app.tracking.editHabit(
        habitId: builtInWaterHabitId,
        edit: const HabitEdit(enabled: false),
        date: app.clock.today(),
      ),
      empty: false,
    ),
    (
      name: 'the Arc paused',
      before: null,
      change: (app) async => pauseServiceOf(app).pause(
        sessionId: await activeId(app),
        frozenFrom: app.clock.today().addDays(1),
      ),
      empty: false,
    ),
    (
      name: 'the Arc on a paused date',
      before: null,
      change: (app) async {
        await pauseServiceOf(app).pause(
          sessionId: await activeId(app),
          frozenFrom: app.clock.today().addDays(1),
        );
        moveTo(app, today.addDays(2));
      },
      empty: true,
    ),
    (
      name: 'the Arc resumed',
      before: (app) async {
        await pauseServiceOf(app).pause(
          sessionId: await activeId(app),
          frozenFrom: app.clock.today().addDays(1),
        );
        moveTo(app, today.addDays(3));
      },
      change: (app) async =>
          pauseServiceOf(app)
              .resume(sessionId: await activeId(app), on: app.clock.today()),
      empty: false,
    ),
    (
      name: 'the Arc completed',
      before: null,
      change: (app) async {
        moveTo(app, day1.addDays(92));
        await app.lifecycle.reconcile();
      },
      empty: true,
    ),
    (
      name: 'the Arc deleted after it ended',
      before: null,
      change: (app) async {
        final id = await activeId(app);
        moveTo(app, day1.addDays(92));
        await app.lifecycle.reconcile();
        await app.winterArc.deleteFinishedArc(id);
      },
      empty: true,
    ),
    (
      name: 'the Arc restarted',
      before: (app) => water(app, 3),
      change: (app) async => restartNow(app, await activeId(app)),
      empty: false,
    ),
    // A restore leaves every reminder off.
    (
      name: 'an Arc of another day restored',
      before: null,
      change: restoreOther,
      empty: true,
    ),
    (
      name: 'an Arc of another day restored, its reminders turned on',
      before: null,
      change: (app) async {
        await restoreOther(app);
        await prefs(
          (p) => p.copyWith(dailyEnabled: true, hydrationEnabled: true),
        );
      },
      empty: false,
    ),
    (
      name: 'the next day',
      before: null,
      change: (app) async => moveTo(app, today.addDays(1)),
      empty: false,
    ),
    (
      name: 'the next week',
      before: null,
      change: (app) async => moveTo(app, today.addDays(7)),
      empty: false,
    ),
    (
      name: 'three weeks away',
      before: null,
      change: (app) async => moveTo(app, today.addDays(21)),
      empty: false,
    ),
    (
      name: 'the date moved back a day',
      before: null,
      change: (app) async => moveTo(app, today.addDays(-1)),
      empty: false,
    ),
    (
      name: 'a zone change on the same date',
      before: null,
      change: (app) => zoneTo(app, 'Asia/Kolkata'),
      empty: false,
    ),
    (
      name: 'a zone change to the date before',
      before: null,
      change: (app) => zoneTo(app, 'America/Los_Angeles'),
      empty: false,
    ),
    (
      name: 'the day clocks change (summer time)',
      before: (app) async => moveTo(app, day1.addDays(12)),
      change: (app) async => moveTo(app, day1.addDays(13)),
      empty: false,
    ),
    (
      name: 'the last days of the Arc',
      before: (app) async => moveTo(app, day1.addDays(88)),
      change: (app) async => moveTo(app, day1.addDays(90)),
      empty: false,
    ),
  ];

  /// Kills after every call of a cold change from [old] to [next], checks
  /// what each leaves and that the next launch repairs it.
  Future<_Mix> killEverywhere(
    Map<int, _Pending> old,
    List<PlannedReminder> next,
  ) async {
    final wanted = _inventory(next);
    plugin.pending = {...old};
    newProcess();
    await apply(next);
    final total = plugin.mutations.length;
    var repeated = 0, missing = 0, obsolete = 0;
    for (var cut = 0; cut < total; cut++) {
      plugin.pending = {...old};
      newProcess();
      plugin.killAfter = cut;
      await expectLater(apply(next), throwsA(isA<PlatformException>()));
      final left = {...plugin.pending};
      final at = 'killed after $cut of $total';

      // Never an identity of neither plan, and never an invented reminder.
      for (final MapEntry(:key, :value) in left.entries) {
        expect(value == old[key] || value == wanted[key], isTrue, reason: at);
      }
      if (next.isNotEmpty) {
        // Never a gap: what was pending stays until its replacement, and
        // an id of both plans is always held.
        if (old.isNotEmpty) expect(left, isNotEmpty, reason: at);
        final common = old.keys.toSet().intersection(wanted.keys.toSet());
        expect(left.keys.toSet().containsAll(common), isTrue, reason: at);
        if (cut <= next.length) {
          expect(left.keys.toSet().containsAll(old.keys), isTrue, reason: at);
        }
      }

      // What the mix gets wrong, by kind and instant.
      final fires = [for (final p in left.values) (p.payload, p.at)];
      final plan = {for (final p in wanted.values) (p.payload, p.at)};
      final now = {
        'repeated': fires.length - fires.toSet().length,
        'missing': plan.difference(fires.toSet()).length,
        'obsolete': fires.toSet().difference(plan).length,
      };
      if (now['repeated']! > repeated) repeated = now['repeated']!;
      // Before the first call nothing has changed: that is the old plan.
      if (now['missing']! > missing) missing = now['missing']!;
      if (now['obsolete']! > obsolete) obsolete = now['obsolete']!;

      // The next launch knows nothing and puts it right.
      newProcess();
      await apply(next);
      expect(plugin.pending, wanted, reason: '$at, then a launch');
    }
    return (repeated: repeated, missing: missing, obsolete: obsolete);
  }

  group('after every change the pending set is exactly the plan', () {
    for (final change in changes) {
      test('${change.name}: warm, cold, and killed at every call', () async {
        await change.before?.call(app);
        final first = await planned();
        await apply(first);
        final old = {...plugin.pending};
        expect(old, _inventory(first));
        expect(plugin.calls, isNot(contains('cancelAll')));

        await change.change(app);
        final next = await planned();
        expect(next.isEmpty, change.empty);
        final wanted = _inventory(next);

        // Warm: the differences only.
        plugin.calls.clear();
        await apply(next);
        expect(plugin.pending, wanted, reason: 'warm');
        if (change.name == 'nothing') expect(plugin.mutations, isEmpty);

        // Cold: the whole plan, then the obsolete ids, one by one.
        plugin.pending = {...old};
        newProcess();
        await apply(next);
        expect(plugin.pending, wanted, reason: 'cold');
        if (next.isEmpty) {
          expect(plugin.mutations, ['cancelAllPendingNotifications']);
        } else {
          final obsolete =
              old.keys.toSet().difference(wanted.keys.toSet()).toList()..sort();
          expect(plugin.mutations, [
            for (final r in next) 'zonedSchedule ${r.id}',
            for (final id in obsolete) 'cancel $id',
          ]);
        }

        final mix = await killEverywhere(old, next);
        printOnFailure('$mix');
        // ignore: avoid_print
        print(
          'MIX | ${change.name} | old ${old.length} | new ${next.length} | '
          'repeated ${mix.repeated} | missing ${mix.missing} | '
          'obsolete ${mix.obsolete}',
        );
        expect(plugin.mostPending, lessThanOrEqualTo(_iosLimit));
        // Doubles only when dates move onto other ids, and then at most one
        // of each planned instant; nowhere else.
        expect(mix.repeated, _repeats[change.name] ?? 0);
      });
    }

    test('the built-in Water removed from a new Arc: no hydration', () async {
      final other = TestApp(memoryDatabase(), FakeClock(DateTime(year)));
      addTearDown(other.db.close);
      moveTo(other, day1, hour: 9);
      await other.winterArc.beginSetup();
      await other.winterArc.deleteSetupHabit(builtInWaterHabitId);
      await other.winterArc.startWinterArc();
      moveTo(other, today);
      await other.reminderStore.save(
        await app.reminderStore.load(),
        at: other.clock.now(),
      );
      await apply(await planned());
      expect(plugin.pending.keys.where((id) => id >= 300), isNotEmpty);
      final next = await other.reminders.reconcile();
      newProcess();
      await apply(next);
      expect(plugin.pending, _inventory(next));
      expect(plugin.pending.keys.where((id) => id >= 300), isEmpty);
      expect(plugin.pending, isNotEmpty);
    });
  });

  group('a cold start', () {
    test('with a matching plan replaces each alarm in place, and cancels '
        'nothing', () async {
      final plan = await planned();
      await apply(plan);
      final old = {...plugin.pending};
      newProcess();
      await apply(plan);
      expect(plugin.pending, old);
      expect(plugin.mutations, [for (final r in plan) 'zonedSchedule ${r.id}']);
    });

    test('with nothing pending schedules the whole plan', () async {
      final plan = await planned();
      await apply(plan);
      expect(plugin.pending, _inventory(plan));
      expect(plugin.mutations.length, plan.length);
    });

    test('with ids of an older plan cancels exactly those, last', () async {
      final plan = await planned();
      await apply(plan);
      final daily = [
        for (final r in plan)
          if (r.kind == ReminderKind.daily) r,
      ];
      newProcess();
      await apply(daily);
      expect(plugin.pending, _inventory(daily));
      final firstCancel = plugin.mutations.indexWhere(
        (c) => c.startsWith('cancel '),
      );
      expect(firstCancel, daily.length);
      expect(
        plugin.mutations.skip(firstCancel),
        everyElement(startsWith('cancel ')),
      );
    });

    test('an unknown pending id outside every plan is cancelled', () async {
      final plan = await planned();
      plugin.pending[999] = (
        title: 'x',
        body: 'x',
        payload: 'x',
        at: DateTime.utc(year, 6),
      );
      await apply(plan);
      expect(plugin.pending, _inventory(plan));
    });
  });

  group('a failure', () {
    /// The next schedule after a failure trusts nothing: whole plan again.
    Future<void> expectFullRecovery(List<PlannedReminder> plan) async {
      plugin.calls.clear();
      await scheduler.schedule(plan);
      expect(plugin.pending, _inventory(plan));
      expect(
        plugin.mutations.where((c) => c.startsWith('zonedSchedule')),
        hasLength(plan.length),
      );
      plugin.calls.clear();
      await scheduler.schedule(plan);
      expect(plugin.mutations, isEmpty, reason: 'then differences only');
    }

    test('reading the pending ids: nothing is touched', () async {
      final plan = await planned();
      await scheduler.schedule(plan);
      final old = {...plugin.pending};
      plugin
        ..calls.clear()
        ..failNext = 'pendingNotificationRequests';
      await expectLater(
        scheduler.schedule(plan),
        throwsA(isA<PlatformException>()),
      );
      expect(plugin.pending, old);
      expect(plugin.mutations, isEmpty);
      await expectFullRecovery(plan);
    });

    test('scheduling: nothing was cancelled', () async {
      final plan = await planned();
      await scheduler.schedule(plan);
      final old = {...plugin.pending};
      await prefs(
        (p) => p.copyWith(
          dailyTime: const ReminderTime(12, 15),
          hydrationEnabled: false,
        ),
      );
      final next = await planned();
      plugin
        ..calls.clear()
        ..failNext = 'zonedSchedule';
      await expectLater(
        scheduler.schedule(next),
        throwsA(isA<PlatformException>()),
      );
      expect(plugin.pending, old);
      expect(plugin.calls.where((c) => c.startsWith('cancel')), isEmpty);
      await expectFullRecovery(next);
    });

    test('cancelling: the whole new plan is already pending', () async {
      await scheduler.schedule(await planned());
      await prefs((p) => p.copyWith(hydrationEnabled: false));
      final next = await planned();
      plugin.failNext = 'cancel';
      await expectLater(
        scheduler.schedule(next),
        throwsA(isA<PlatformException>()),
      );
      for (final MapEntry(:key, :value) in _inventory(next).entries) {
        expect(plugin.pending[key], value);
      }
      expect(plugin.pending.keys.where((id) => id >= 300), isNotEmpty);
      await expectFullRecovery(next);
    });

    test(
      'in the explicit cancelAll: the next schedule is a full one',
      () async {
        final plan = await planned();
        await scheduler.schedule(plan);
        plugin.failNext = 'cancelAllPendingNotifications';
        await expectLater(
          scheduler.cancelAll(),
          throwsA(isA<PlatformException>()),
        );
        await expectFullRecovery(plan);
      },
    );

    test('is reported by the service, and is not retried by it', () async {
      final service = ReminderService(
        sessions: app.sessions,
        progress: app.progress,
        preferences: app.reminderStore,
        scheduler: scheduler,
        clock: app.clock,
      );
      await service.reconcile();
      plugin
        ..calls.clear()
        ..failNext = 'cancel';
      await prefs((p) => p.copyWith(reflectionEnabled: false));
      await expectLater(service.reconcile(), throwsA(isA<PlatformException>()));
      expect(
        plugin.calls.where((c) => c == 'pendingNotificationRequests'),
        hasLength(1),
      );
      final plan = await service.reconcile();
      expect(plugin.pending, _inventory(plan));
    });
  });

  test('the explicit cancelAll leaves nothing, and what follows schedules '
      'everything', () async {
    final plan = await planned();
    await scheduler.schedule(plan);
    await scheduler.cancelAll();
    expect(plugin.pending, isEmpty);
    await scheduler.schedule(plan);
    expect(plugin.pending, _inventory(plan));
  });

  test(
    'without notification permission the plan is still kept exact',
    () async {
      // Permission gates showing, not alarms: nothing here asks for it.
      final plan = await planned();
      await scheduler.schedule(plan);
      expect(plugin.pending, _inventory(plan));
      expect(
        plugin.calls.where((c) => c.toLowerCase().contains('permission')),
        isEmpty,
      );
    },
  );

  group('capacity and shown notifications', () {
    test('every id any plan can use, together, fits iOS’s 64', () {
      expect(ReminderPlanner.maxPending, lessThan(_iosLimit));
      expect(ReminderPlanner.maxPending, 63);
    });

    test('a full plan replaced by another full plan never passes 63, on '
        'iOS as well', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      IOSFlutterLocalNotificationsPlugin.registerWith();
      newProcess();
      final full = await planned();
      expect(full.length, 63);
      await apply(full);
      plugin.mostPending = 0;
      // Every reminder differs, on the same ids.
      moveTo(app, today.addDays(1), hour: 5);
      final next = await planned();
      expect(next.length, 63);
      newProcess();
      await apply(next);
      expect(plugin.pending, _inventory(next));
      expect(plugin.mostPending, 63);
      final mix = await killEverywhere(_inventory(full), next);
      expect(plugin.mostPending, 63);
      expect(mix.repeated, lessThanOrEqualTo(7));
    });

    test('an Android reminder already shown stays when its id leaves the '
        'plan', () async {
      await apply(await planned());
      plugin.shown.add((tag: null, id: 300));
      await prefs((p) => p.copyWith(hydrationEnabled: false));
      await apply(await planned());
      expect(plugin.pending.keys.where((id) => id >= 300), isEmpty);
      expect(plugin.shown, {(tag: null, id: 300)});
    });
  });
}
