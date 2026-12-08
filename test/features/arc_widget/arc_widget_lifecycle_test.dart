import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/arc_refresh.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/core/errors/action_result.dart';
import 'package:nextrep/core/errors/app_failure.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/data/android_arc_widget.dart';
import 'package:nextrep/domain/backup/backup_service.dart';
import 'package:nextrep/domain/winter_arc/arc_restart.dart';
import 'package:nextrep/features/arc_restart/restart_actions.dart';
import 'package:nextrep/features/arc_widget/arc_widget_platform.dart';
import 'package:nextrep/features/backup/backup_controller.dart';
import 'package:nextrep/features/summary/arc_removal.dart';

import '../../support/arcs.dart';
import '../../support/fakes.dart';
import '../../support/pause_support.dart';
import '../../support/restart_support.dart';
import '../../support/review_app.dart';
import '../../support/review_db.dart';

/// Records what the app asks of the widget coordinator. [onInvalidate]
/// runs at the moment of the invalidation, to see what storage holds then.
final class FakeArcWidgetPlatform implements ArcWidgetPlatform {
  final events = <String>[];
  bool failInvalidate = false;
  Future<void> Function()? onInvalidate;
  var _next = 1;

  @override
  Future<String> Function()? builder;

  List<String> get publishes => [
    for (final e in events)
      if (e.startsWith('P:')) e.substring(2),
  ];

  @override
  void requestPublish(String reason) => events.add('P:$reason');

  @override
  Future<ArcWidgetHold> invalidate(String reason) async {
    await onInvalidate?.call();
    if (failInvalidate) {
      events.add('X-failed:$reason');
      throw const PersistenceFailure('Widget snapshot was not invalidated');
    }
    final hold = ArcWidgetHold(_next++, reason);
    events.add('X:$reason#${hold.id}');
    return hold;
  }

  @override
  void release(ArcWidgetHold hold) => events.add('R:${hold.reason}#${hold.id}');
}

/// Runs [body] in the test's fake-async zone, pumping until it completes
/// (the in-memory database answers on the zone's own event loop).
Future<T> settle<T>(WidgetTester tester, Future<T> Function() body) async {
  var done = false;
  late T value;
  Object? error;
  StackTrace? stack;
  unawaited(
    body().then(
      (v) {
        value = v;
        done = true;
      },
      onError: (Object e, StackTrace s) {
        error = e;
        stack = s;
        done = true;
      },
    ),
  );
  for (var i = 0; i < 200 && !done; i++) {
    await tester.pump(const Duration(milliseconds: 10));
  }
  if (!done) fail('did not complete');
  if (error != null) Error.throwWithStackTrace(error!, stack!);
  return value;
}

void main() {
  group('withArcWidgetInvalidated', () {
    test('invalidates, runs, then releases its own hold', () async {
      final widgets = FakeArcWidgetPlatform();
      final result = await withArcWidgetInvalidated(
        widgets,
        'restore',
        () async {
          widgets.events.add('op');
          return 7;
        },
      );
      expect(result, 7);
      expect(widgets.events, ['X:restore#1', 'op', 'R:restore#1']);
    });

    test('a failed operation still releases, and its error is kept', () async {
      final widgets = FakeArcWidgetPlatform();
      await expectLater(
        withArcWidgetInvalidated<void>(widgets, 'restart', () async {
          throw const PersistenceFailure('disk');
        }),
        throwsA(isA<PersistenceFailure>()),
      );
      expect(widgets.events, ['X:restart#1', 'R:restart#1']);
    });

    test('a failed invalidation never runs the operation', () async {
      final widgets = FakeArcWidgetPlatform()..failInvalidate = true;
      var ran = false;
      await expectLater(
        withArcWidgetInvalidated(widgets, 'deleteArc', () async => ran = true),
        throwsA(isA<PersistenceFailure>()),
      );
      expect(ran, isFalse);
      expect(widgets.events, ['X-failed:deleteArc']);
    });
  });

  group('AndroidArcWidgetPlatform', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel(AndroidArcWidgetPlatform.channelName);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late List<MethodCall> calls;

    setUp(() => calls = []);
    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    void native(Future<Object?>? Function(MethodCall call) answer) =>
        messenger.setMockMethodCallHandler(channel, (call) {
          calls.add(call);
          return answer(call);
        });

    test('requests carry a reason and a numbered hold, nothing else', () async {
      native((_) async => true);
      final widgets = AndroidArcWidgetPlatform();
      widgets.requestPublish('launch');
      final hold = await widgets.invalidate('restore');
      widgets.release(hold);
      final second = await widgets.invalidate('restart');
      await pumpEventQueue();
      expect(hold.id, 1);
      expect(second.id, 2);
      expect(calls.map((c) => c.method), [
        'requestPublish',
        'invalidate',
        'release',
        'invalidate',
      ]);
      expect(calls.map((c) => c.arguments), [
        {'reason': 'launch'},
        {'reason': 'restore', 'hold': 1},
        {'reason': 'restore', 'hold': 1},
        {'reason': 'restart', 'hold': 2},
      ]);
    });

    for (final (name, answer) in <(String, Future<Object?> Function())>[
      (
        'a native error',
        () async => throw PlatformException(code: 'invalidate_failed'),
      ),
      ('a false reply', () async => false),
      ('no coordinator', () async => throw MissingPluginException()),
    ]) {
      test('$name fails closed and releases the hold it may hold', () async {
        native((call) => call.method == 'invalidate' ? answer() : null);
        final widgets = AndroidArcWidgetPlatform();
        await expectLater(
          widgets.invalidate('cancelSetup'),
          throwsA(isA<PersistenceFailure>()),
        );
        await pumpEventQueue();
        expect(calls.map((c) => c.method), ['invalidate', 'release']);
        expect(calls.last.arguments, {'reason': 'cancelSetup', 'hold': 1});
      });
    }

    test('a timed-out invalidation fails closed and releases', () async {
      final never = Completer<Object?>();
      native((call) => call.method == 'invalidate' ? never.future : null);
      final widgets = AndroidArcWidgetPlatform(
        invalidationTimeout: const Duration(milliseconds: 20),
      );
      await expectLater(
        widgets.invalidate('restore'),
        throwsA(isA<PersistenceFailure>()),
      );
      await pumpEventQueue();
      expect(calls.map((c) => c.method), ['invalidate', 'release']);
    });

    test('a failed publish request never throws', () async {
      native((_) async => throw PlatformException(code: 'x'));
      AndroidArcWidgetPlatform().requestPublish('pause');
      await pumpEventQueue();
      expect(calls.single.method, 'requestPublish');
    });

    Future<Object?> buildFromNative() async {
      final reply = Completer<ByteData?>();
      await messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(const MethodCall('buildSnapshot')),
        reply.complete,
      );
      return channel.codec.decodeEnvelope((await reply.future)!);
    }

    test('buildSnapshot: not ready, built, or failed', () async {
      final widgets = AndroidArcWidgetPlatform();
      expect(await buildFromNative(), {'outcome': 'notReady'});
      widgets.builder = () async => '{"format":1}';
      expect(await buildFromNative(), {
        'outcome': 'ok',
        'json': '{"format":1}',
      });
      widgets.builder = () async => throw const PersistenceFailure('db');
      expect(await buildFromNative(), {'outcome': 'failed'});
    });
  });

  group('the routed app', () {
    late TestApp app;
    late FakeArcWidgetPlatform widgets;

    // Created inside each widget test: the database must live in the
    // test's fake-async zone.
    void fresh() {
      app = TestApp(memoryDatabase(), FakeClock(DateTime(2026, 12, 8, 9)));
      widgets = FakeArcWidgetPlatform();
      addTearDown(app.db.close);
    }

    Future<ProviderContainer> launch(WidgetTester tester, String route) async {
      await tester.pumpWidget(
        reviewApp(
          app.db,
          app.clock,
          route,
          overrides: [arcWidgetPlatformProvider.overrideWithValue(widgets)],
        ),
      );
      await tester.pumpAndSettle();
      return ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      );
    }

    Future<void> shutDown(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    }

    testWidgets('launch registers the builder and asks for a publish', (
      tester,
    ) async {
      fresh();
      await startRolling(app, LocalDate(2026, 12, 8));
      await launch(tester, AppRoutes.today);
      expect(widgets.publishes, contains('launch'));
      expect(widgets.builder, isNotNull);
      final json = await settle(tester, widgets.builder!);
      final snap = jsonDecode(json) as Map<String, Object?>;
      expect(snap['home'], 'active');
      expect(snap['generatedOn'], '2026-12-08');
      await shutDown(tester);
      expect(widgets.builder, isNull, reason: 'detached with the app');
    });

    testWidgets('every persisted change, arc deletion, pause, resume and '
        'midnight asks again', (tester) async {
      fresh();
      await startRolling(app, LocalDate(2026, 12, 8));
      app.clock.current = DateTime(2026, 12, 8, 23, 59, 30);
      final container = await launch(tester, AppRoutes.today);
      widgets.events.clear();

      container.read(arcRefreshProvider.notifier).changed();
      container.read(arcsChangedProvider.notifier).changed();
      await tester.pump();
      expect(widgets.publishes, ['arcRefresh', 'arcsChanged']);

      widgets.events.clear();
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
      expect(widgets.publishes, ['pause']);
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(widgets.publishes, contains('resume'));

      widgets.events.clear();
      app.clock.current = DateTime(2026, 12, 9, 0, 0, 2);
      await tester.pump(const Duration(seconds: 40));
      await tester.pumpAndSettle();
      expect(widgets.publishes, contains('midnight'));
      await shutDown(tester);
    });
  });

  group('destructive operations invalidate first, and fail closed', () {
    late TestApp app;
    late FakeArcWidgetPlatform widgets;
    late WidgetRef ref;

    // Created inside each widget test: the database must live in the
    // test's fake-async zone.
    void fresh() {
      app = TestApp(memoryDatabase(), FakeClock(DateTime(2026, 12, 8, 9)));
      widgets = FakeArcWidgetPlatform();
      addTearDown(app.db.close);
    }

    Future<void> mount(WidgetTester tester) async {
      await tester.pumpWidget(
        reviewScope(
          app.db,
          app.clock,
          overrides: [arcWidgetPlatformProvider.overrideWithValue(widgets)],
          child: Consumer(
            builder: (context, r, _) {
              ref = r;
              return const SizedBox();
            },
          ),
        ),
      );
    }

    testWidgets('Cancel Setup', (tester) async {
      fresh();
      at(app, LocalDate(2026, 12, 8));
      await app.winterArc.beginSetup();
      await mount(tester);
      // Observed at the moment of the invalidation (an expect can't run
      // while the tester pumps).
      widgets.onInvalidate = () async => widgets.events.add(
        await app.sessions.currentSession() == null
            ? 'setup gone'
            : 'setup still there',
      );
      final result = await settle(
        tester,
        () => ref.read(arcRemovalProvider).cancelSetup(),
      );
      expect(result, isA<ActionSuccess<String>>());
      expect(widgets.events.take(3), [
        'setup still there',
        'X:cancelSetup#1',
        'R:cancelSetup#1',
      ]);
      expect(await settle(tester, app.sessions.currentSession), isNull);
    });

    testWidgets('Cancel Setup refused when the snapshot cannot be deleted', (
      tester,
    ) async {
      fresh();
      at(app, LocalDate(2026, 12, 8));
      await app.winterArc.beginSetup();
      await mount(tester);
      widgets.failInvalidate = true;
      final result = await settle(
        tester,
        () => ref.read(arcRemovalProvider).cancelSetup(),
      );
      expect(result, isA<ActionFailure<String>>());
      expect(await settle(tester, app.sessions.currentSession), isNotNull);
      expect(widgets.events, ['X-failed:cancelSetup']);
    });

    testWidgets('Delete a finished Arc, and its refusal', (tester) async {
      fresh();
      final arc = await runFirstArc(app);
      await mount(tester);
      widgets.failInvalidate = true;
      final refused = await settle(
        tester,
        () => ref.read(arcRemovalProvider).deleteFinishedArc(arc.id),
      );
      expect(refused, isA<ActionFailure<String>>());
      expect(
        await settle(tester, () => app.sessions.sessionById(arc.id)),
        isNotNull,
      );

      widgets
        ..failInvalidate = false
        ..events.clear()
        ..onInvalidate = () async => widgets.events.add(
          await app.sessions.sessionById(arc.id) == null
              ? 'arc gone'
              : 'arc still there',
        );
      final deleted = await settle(
        tester,
        () => ref.read(arcRemovalProvider).deleteFinishedArc(arc.id),
      );
      expect(deleted, isA<ActionSuccess<String>>());
      expect(widgets.events.take(3), [
        'arc still there',
        'X:deleteArc#1',
        'R:deleteArc#1',
      ]);
      expect(
        await settle(tester, () => app.sessions.sessionById(arc.id)),
        isNull,
      );
    });

    testWidgets('Restart, and its refusal', (tester) async {
      fresh();
      final day1 = LocalDate(2026, 12, 1);
      final arc = await startRolling(app, day1);
      await liveDays(app, day1, day1.addDays(5));
      at(app, day1.addDays(6), hour: 12);
      final preview = await restartServiceOf(app).preview(arc.id);
      await mount(tester);

      widgets.failInvalidate = true;
      final refused = await settle(
        tester,
        () => runRestart(
          ref,
          sessionId: arc.id,
          shownOn: preview.today,
          shownClosedOn: preview.closedOn!,
        ),
      );
      expect(refused, isA<ActionFailure<RestartOutcome>>());
      expect(
        (await settle(tester, () => app.sessions.sessionById(arc.id)))!.status,
        arc.status,
      );

      widgets
        ..failInvalidate = false
        ..events.clear();
      final restarted = await settle(
        tester,
        () => runRestart(
          ref,
          sessionId: arc.id,
          shownOn: preview.today,
          shownClosedOn: preview.closedOn!,
        ),
      );
      expect(restarted, isA<ActionSuccess<RestartOutcome>>());
      expect(widgets.events.take(2), ['X:restart#1', 'R:restart#1']);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('Restore, and its refusal', (tester) async {
      fresh();
      await startRolling(app, LocalDate(2026, 12, 1));
      final export = await app.backup.export();
      final backup = await app.backup.inspect(export.bytes);
      // Something to replace: today's progress, not in the backup.
      at(app, LocalDate(2026, 12, 8));
      await completeHabit(app, 'water');
      await mount(tester);

      widgets.failInvalidate = true;
      final before = await settle(tester, () => dumpOf(app.db));
      final refused = await settle(
        tester,
        () => ref.read(backupControllerProvider.notifier).restore(backup),
      );
      expect(refused, isA<ActionFailure<RestoreOutcome>>());
      expect(await settle(tester, () => dumpOf(app.db)), before);

      widgets
        ..failInvalidate = false
        ..events.clear();
      final restored = await settle(
        tester,
        () => ref.read(backupControllerProvider.notifier).restore(backup),
      );
      expect(restored, isA<ActionSuccess<RestoreOutcome>>());
      expect(widgets.events.take(2), ['X:restore#1', 'R:restore#1']);
    });
  });

  // 13E2 review, F3: the invalidation succeeded, then the operation's own
  // write fails (a fault injected with temporary SQLite triggers on the
  // test database, so it fails inside the operation's transaction). The
  // user sees a failure, nothing changed, and the hold is released, which
  // republishes the unchanged data. Never a false success.
  group('an operation that fails after the invalidation', () {
    late TestApp app;
    late FakeArcWidgetPlatform widgets;
    late WidgetRef ref;

    void fresh() {
      app = TestApp(memoryDatabase(), FakeClock(DateTime(2026, 12, 8, 9)));
      widgets = FakeArcWidgetPlatform();
      addTearDown(app.db.close);
    }

    Future<void> mount(WidgetTester tester) async {
      await tester.pumpWidget(
        reviewScope(
          app.db,
          app.clock,
          overrides: [arcWidgetPlatformProvider.overrideWithValue(widgets)],
          child: Consumer(
            builder: (context, r, _) {
              ref = r;
              return const SizedBox();
            },
          ),
        ),
      );
    }

    /// Every insert, update or delete of an Arc session now aborts.
    Future<void> failSessionWrites(
      WidgetTester tester,
    ) => settle(tester, () async {
      for (final op in ['INSERT', 'UPDATE', 'DELETE']) {
        await app.db.customStatement(
          'CREATE TEMP TRIGGER injected_$op BEFORE $op ON winter_arc_sessions '
          "BEGIN SELECT RAISE(ABORT, 'injected fault'); END",
        );
      }
    });

    Future<void> expectFailedAndReleased<T>(
      WidgetTester tester,
      Future<ActionResult<T>> Function() operation,
      String reason,
    ) async {
      final before = await settle(tester, () => dumpOf(app.db));
      widgets.events.clear();
      final result = await settle(tester, operation);
      expect(result, isA<ActionFailure<T>>(), reason: reason);
      expect(
        await settle(tester, () => dumpOf(app.db)),
        before,
        reason: reason,
      );
      expect(widgets.events.take(2), ['X:$reason#1', 'R:$reason#1']);
    }

    testWidgets('Cancel Setup', (tester) async {
      fresh();
      at(app, LocalDate(2026, 12, 8));
      await app.winterArc.beginSetup();
      await mount(tester);
      await failSessionWrites(tester);
      await expectFailedAndReleased(
        tester,
        () => ref.read(arcRemovalProvider).cancelSetup(),
        'cancelSetup',
      );
    });

    testWidgets('Delete a finished Arc', (tester) async {
      fresh();
      final arc = await runFirstArc(app);
      await mount(tester);
      await failSessionWrites(tester);
      await expectFailedAndReleased(
        tester,
        () => ref.read(arcRemovalProvider).deleteFinishedArc(arc.id),
        'deleteArc',
      );
    });

    testWidgets('Restart', (tester) async {
      fresh();
      final day1 = LocalDate(2026, 12, 1);
      final arc = await startRolling(app, day1);
      await liveDays(app, day1, day1.addDays(5));
      at(app, day1.addDays(6), hour: 12);
      final preview = await restartServiceOf(app).preview(arc.id);
      await mount(tester);
      await failSessionWrites(tester);
      await expectFailedAndReleased(
        tester,
        () => runRestart(
          ref,
          sessionId: arc.id,
          shownOn: preview.today,
          shownClosedOn: preview.closedOn!,
        ),
        'restart',
      );
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('Restore', (tester) async {
      fresh();
      await startRolling(app, LocalDate(2026, 12, 1));
      final export = await app.backup.export();
      final backup = await app.backup.inspect(export.bytes);
      at(app, LocalDate(2026, 12, 8));
      await completeHabit(app, 'water');
      await mount(tester);
      await failSessionWrites(tester);
      await expectFailedAndReleased(
        tester,
        () => ref.read(backupControllerProvider.notifier).restore(backup),
        'restore',
      );
    });
  });
}
