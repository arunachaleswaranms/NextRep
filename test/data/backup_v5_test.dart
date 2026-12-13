import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/core/errors/app_failure.dart';
import 'package:nextrep/data/drift_feedback_preferences_repository.dart';
import 'package:nextrep/data/drift_arc_activity_repository.dart';
import 'package:nextrep/domain/backup/backup_codec.dart';
import 'package:nextrep/domain/backup/backup_document.dart';
import 'package:nextrep/domain/backup/backup_validator.dart';
import 'package:nextrep/domain/feedback/feedback_preferences.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/domain/weekly_focus/weekly_focus.dart';

import '../support/arcs.dart';
import '../support/backup_formats.dart';
import '../support/fakes.dart';
import '../support/reconciliation.dart';
import '../support/restart_support.dart';
import '../support/review_db.dart';

/// Phase 13F: backup format 5 (WEEKLY_FOCUS_SPEC § 6.4, WF-A13, WF-A14).
/// The app writes format 5 only, with a required, possibly empty `focus`
/// list per Arc, and reads formats 1 to 5. All data is synthetic.

typedef Json = Map<String, dynamic>;

Json _json(Uint8List bytes) => jsonDecode(utf8.decode(bytes)) as Json;

Uint8List _mutate(Uint8List bytes, void Function(Json json) change) {
  final json = _json(bytes);
  change(json);
  final body = {...json}..remove('checksum');
  json['checksum'] = {
    'algorithm': 'sha256',
    'value': BackupCodec.checksumOf(body),
  };
  return Uint8List.fromList(utf8.encode(jsonEncode(json)));
}

Json _data(Json json) => json['data'] as Json;
Json _arc(Json json, int i) => (_data(json)['arcs'] as List)[i] as Json;
List<dynamic> _focus(Json json, int i) => _arc(json, i)['focus'] as List;

ValidatedBackup _read(Uint8List bytes) =>
    BackupValidator.validate(BackupCodec.decode(bytes));

Matcher _rejectedAs(BackupProblem problem, [String? detail]) => throwsA(
  isA<BackupFailure>()
      .having((f) => f.problem, 'problem', problem)
      .having((f) => f.message, 'message', contains(detail ?? '')),
);

/// Day [n] of an Arc started on Monday 7 September 2026, at [hour].
DateTime _day(int n, [int hour = 9]) => DateTime(2026, 9, 6 + n, hour);

Future<void> _glass(TestApp app) => app.tracking.perform(
  habitId: 'water',
  action: HabitAction.increment,
  date: app.clock.today(),
);

/// Through the real services: Arc 1 from 7 Sep with a Week 1 focus
/// (water), a Week 2 focus chosen then cleared, ended by Restart on Day 10
/// (16 Sep); Arc 2 from that day with a Week 1 focus (workout). Exported on
/// 17 Sep.
Future<TestApp> _source() async {
  final app = TestApp(memoryDatabase(), FakeClock(_day(1, 8)));
  await app.winterArc.beginSetup();
  final first = await app.winterArc.startWinterArc();
  app.clock.current = _day(3, 10);
  await _glass(app);
  await app.weeklyFocus.choose(
    sessionId: first.id,
    shownWeek: 1,
    habitId: 'water',
  );
  app.clock.current = _day(9, 10);
  await _glass(app);
  await app.weeklyFocus.choose(
    sessionId: first.id,
    shownWeek: 2,
    habitId: 'workout',
  );
  app.clock.current = _day(9, 11);
  await app.weeklyFocus.clear(sessionId: first.id, shownWeek: 2);
  app.clock.current = _day(10, 9);
  final restarted = await restartNow(app, first.id);
  app.clock.current = _day(10, 12);
  await app.weeklyFocus.choose(
    sessionId: restarted.started.id,
    shownWeek: 1,
    habitId: 'workout',
  );
  app.clock.current = _day(11, 9);
  return app;
}

/// A device with its own Arc and its own focus, which every restore
/// replaces.
Future<TestApp> _device() async {
  final app = TestApp(memoryDatabase(), FakeClock(DateTime(2026, 8, 3, 8)));
  await app.winterArc.beginSetup();
  final arc = await app.winterArc.startWinterArc();
  app.clock.current = DateTime(2026, 8, 4, 9);
  await app.weeklyFocus.choose(
    sessionId: arc.id,
    shownWeek: 1,
    habitId: 'water',
  );
  app.clock.current = _day(11, 10);
  return app;
}

void main() {
  late TestApp source;
  late Uint8List v5;

  setUpAll(() async {
    source = await _source();
    v5 = (await source.backup.export()).bytes;
  });
  tearDownAll(() => source.db.close());

  group('writing format 5', () {
    test('the app writes format 5 and reads 1 to 5', () {
      expect(BackupFormat.formatVersion, 5);
      expect(BackupFormat.readableVersions, {1, 2, 3, 4, 5});
      expect(_json(v5)['formatVersion'], 5);
    });

    test('every arc has its focus list: by week, a cleared focus as null, '
        'changedAt as a UTC timestamp', () {
      final json = _json(v5);
      expect(_focus(json, 0), [
        {'week': 1, 'habitId': 'water', 'changedAt': _iso(_day(3, 10))},
        {'week': 2, 'habitId': null, 'changedAt': _iso(_day(9, 11))},
      ]);
      expect(_focus(json, 1), [
        {'week': 1, 'habitId': 'workout', 'changedAt': _iso(_day(10, 12))},
      ]);
    });

    test('an arc with no focus writes an empty list, never nothing', () async {
      final app = TestApp(memoryDatabase(), FakeClock(_day(1, 8)));
      addTearDown(app.db.close);
      await app.winterArc.beginSetup();
      final bytes = (await app.backup.export()).bytes;
      expect(_json(bytes)['formatVersion'], 5);
      expect(_focus(_json(bytes), 0), isEmpty);
      final empty = (await TestApp(
        memoryDatabase(),
        FakeClock(_day(1)),
      ).backup.export()).bytes;
      expect(_json(empty)['formatVersion'], 5, reason: 'even with no arc');
    });

    test('encoding is deterministic', () {
      expect(BackupCodec.encode(BackupCodec.decode(v5)), v5);
    });
  });

  group('restoring format 5 (WF-A13)', () {
    test('every focus row returns, cleared rows included, under the shifted '
        'arc ids; the device\'s own focus is gone', () async {
      final device = await _device();
      addTearDown(device.db.close);
      final deviceArc = (await device.sessions.listSessions()).single.id;
      await device.backup.restore(await device.backup.inspect(v5));
      final arcs = await device.sessions.listSessions();
      expect(arcs.map((a) => a.id), everyElement(greaterThan(deviceArc)));
      expect(
        await dumpOf(device.db, renumberSessions: true),
        await dumpOf(source.db, renumberSessions: true),
      );
      final rows = await device.db.select(device.db.weeklyFocuses).get();
      expect(rows, hasLength(3));
      expect(rows.where((r) => r.habitId == null), hasLength(1));
      expect(
        rows.map((r) => r.sessionId).toSet(),
        arcs.map((a) => a.id).toSet(),
      );
    });

    test('restored changedAt is evidence: the latest recorded instant sees '
        'it, and the restored guard refuses what the source refused', () async {
      final device = await _device();
      addTearDown(device.db.close);
      await device.backup.restore(await device.backup.inspect(v5));
      final current = (await device.sessions.currentSession())!;
      expect(
        await queryLatestRecordedInstant(device.db, current.id),
        _day(10, 12),
      );
      device.clock.current = _day(10, 11); // before the focus was chosen
      final refusal = await device.weeklyFocus.choose(
        sessionId: current.id,
        shownWeek: 1,
        habitId: 'water',
      );
      expect(
        refusal,
        isA<WeeklyFocusRefused>().having(
          (r) => r.blocker,
          'blocker',
          WeeklyFocusBlocker.clockBehindLatestWrite,
        ),
      );
    });

    test('an export of the restored data is the same file but for its '
        'export time', () async {
      final device = await _device();
      addTearDown(device.db.close);
      await device.backup.restore(await device.backup.inspect(v5));
      final again = _json((await device.backup.export()).bytes);
      final original = _json(v5);
      for (final (i, arc) in (_data(again)['arcs'] as List).indexed) {
        expect((arc as Json)['focus'], _focus(original, i));
      }
    });

    test('inspecting writes nothing', () async {
      final device = await _device();
      addTearDown(device.db.close);
      final before = await snapshotAll(device.db);
      await device.backup.inspect(v5);
      expect(await snapshotAll(device.db), before);
    });
  });

  group('older formats restore with no focus (WF-A13)', () {
    for (final (name, bytes) in [
      ('format 1 (Phase 5, genuine)', () => _fixture('phase5_backup_v1')),
      ('format 2 (v1.1, genuine)', () => _fixture('v1_1_backup_v2')),
      ('format 3 (v1.2.0, genuine)', () => _fixture('v1_2_0_backup_v3')),
      ('format 4 (v1.3.0, genuine)', () => _fixture('v1_3_0_backup_v4')),
    ]) {
      test(
        '$name: restore replaces everything, so no focus survives',
        () async {
          final device = await _device();
          addTearDown(device.db.close);
          expect(
            await device.db.select(device.db.weeklyFocuses).get(),
            hasLength(1),
          );
          final backup = await device.backup.inspect(bytes());
          for (final arc in backup.data.arcs) {
            expect(arc.focus, isEmpty);
          }
          await device.backup.restore(backup);
          expect(
            await device.db.select(device.db.weeklyFocuses).get(),
            isEmpty,
          );
          expect(
            await device.db.customSelect('PRAGMA foreign_key_check').get(),
            isEmpty,
          );
        },
      );
    }

    test(
      'the genuine v1.3.0 file (format 4, written by v1.3.0\'s own '
      'services and exporter) restores as stored: pauses, the ended Arc, '
      'sound settings; no focus; every Arc reconciles; nothing awarded',
      () async {
        final bytes = _fixture('v1_3_0_backup_v4');
        final json = _json(bytes);
        expect((json['formatVersion'], json['appVersion']), (4, '1.3.0'));
        final device = await _device();
        addTearDown(device.db.close);
        // The fixture was exported on 9 Apr 2027.
        device.clock.current = DateTime(2027, 4, 9, 18);
        await device.backup.restore(await device.backup.inspect(bytes));
        final arcs = await device.sessions.listSessions();
        expect(
          {for (final a in arcs) a.status.name},
          {'completed', 'ended', 'active'},
        );
        expect(arcs.expand((a) => a.freezes), hasLength(4));
        expect(
          await DriftFeedbackPreferencesRepository(device.db).load(),
          const FeedbackPreferences(
            soundsEnabled: false,
            soundTheme: SoundTheme.warmEmber,
          ),
        );
        expect(await device.db.select(device.db.weeklyFocuses).get(), isEmpty);
        final ledger = await xpRows(device.db);
        await device.lifecycle.reconcile();
        await device.achievements.reconcile();
        expect(await xpRows(device.db), ledger, reason: 'no XP awarded');
        await expectAllArcsReconcile(device, context: 'v1.3.0 format 4');
        // Re-exported by this build: format 5, the same arcs, empty focus.
        final again = _json((await device.backup.export()).bytes);
        expect(again['formatVersion'], 5);
        for (final (i, _) in (_data(again)['arcs'] as List).indexed) {
          expect(_focus(again, i), isEmpty);
        }
      },
    );

    test('format 4 has no focus field: one is refused, not ignored', () {
      // The source's data without its focus rows, as v1.3 wrote it.
      final v4 = asFormat4(
        _mutate(v5, (j) {
          for (final arc in _data(j)['arcs'] as List) {
            (arc as Json)['focus'] = <Object?>[];
          }
        }),
      );
      expect(_read(v4).data.arcs.every((a) => a.focus.isEmpty), isTrue);
      expect(
        () => _read(_mutate(v4, (j) => _arc(j, 0)['focus'] = [])),
        _rejectedAs(BackupProblem.invalidData, 'unknown field'),
      );
    });

    test('a format-5 file without a focus list is refused', () {
      expect(
        () => _read(_mutate(v5, (j) => _arc(j, 0).remove('focus'))),
        _rejectedAs(BackupProblem.invalidData, 'focus: missing field'),
      );
      expect(
        () => _read(_mutate(v5, (j) => _arc(j, 0)['focus'] = null)),
        _rejectedAs(BackupProblem.invalidData, 'expected a list'),
      );
    });
  });

  group('format-5 validation (WF-A14)', () {
    void rejects(void Function(Json json) change, String detail) => expect(
      () => _read(_mutate(v5, change)),
      _rejectedAs(BackupProblem.invalidData, detail),
    );
    Json row(Json json, int arc, int i) => _focus(json, arc)[i] as Json;

    test('accepts a cleared focus (habitId null)', () {
      final read = _read(v5);
      expect(read.data.arcs.first.focus.last.habitId, isNull);
      expect(read.data.arcs.first.focus.last.isCleared, isTrue);
    });

    test('a week outside 1..13', () {
      for (final week in [0, 14, -1, 99]) {
        rejects((j) => row(j, 0, 0)['week'] = week, 'integer out of range');
      }
      rejects((j) => row(j, 0, 0)['week'] = '1', 'expected an integer');
    });

    test('a duplicate week', () {
      rejects((j) => row(j, 0, 1)['week'] = 1, 'duplicate week');
    });

    test('an unknown habit, or an empty habit id', () {
      rejects(
        (j) => row(j, 0, 0)['habitId'] = 'custom_unknown',
        'unknown habit',
      );
      rejects((j) => row(j, 0, 0)['habitId'] = '', 'expected non-empty text');
    });

    test('a missing, invalid or extra field', () {
      rejects((j) => row(j, 0, 0).remove('changedAt'), 'missing field');
      rejects((j) => row(j, 0, 0)['changedAt'] = null, 'expected a timestamp');
      rejects(
        (j) => row(j, 0, 0)['changedAt'] = '2026-09-09 10:00',
        'expected an ISO-8601 UTC timestamp',
      );
      rejects((j) => row(j, 0, 0).remove('habitId'), 'missing field');
      rejects((j) => row(j, 0, 0)['locked'] = true, 'unknown field');
    });

    test('a focus on an arc in setup', () async {
      final app = TestApp(memoryDatabase(), FakeClock(_day(1, 8)));
      addTearDown(app.db.close);
      await app.winterArc.beginSetup();
      final setup = (await app.backup.export()).bytes;
      expect(
        () => _read(
          _mutate(setup, (j) {
            _focus(
              j,
              0,
            ).add({'week': 1, 'habitId': null, 'changedAt': _iso(_day(1, 9))});
          }),
        ),
        _rejectedAs(
          BackupProblem.invalidData,
          'an arc in setup has no history',
        ),
      );
    });

    test('a week before the join week (seasonal late join)', () async {
      final app = TestApp(memoryDatabase(), FakeClock(DateTime(2026, 10, 20)));
      addTearDown(app.db.close);
      await joinSeason(app, DateTime(2026, 10, 20)); // Day 20: Week 3
      app.clock.current = DateTime(2026, 10, 20, 10);
      final season = (await app.sessions.listSessions()).single;
      expect(
        await app.weeklyFocus.choose(
          sessionId: season.id,
          shownWeek: 3,
          habitId: 'water',
        ),
        isA<WriteWeeklyFocus>(),
      );
      final bytes = (await app.backup.export()).bytes;
      expect(_read(bytes).data.arcs.single.focus.single.week, 3);
      for (final week in [1, 2]) {
        expect(
          () => _read(_mutate(bytes, (j) => row(j, 0, 0)['week'] = week)),
          _rejectedAs(BackupProblem.invalidData, 'before the join week'),
        );
      }
    });

    test('a week that starts after the export', () {
      // Arc 2 started 16 Sep, exported 17 Sep: Week 2 starts 23 Sep.
      rejects((j) => row(j, 1, 0)['week'] = 2, 'week starts after the export');
      rejects((j) => row(j, 1, 0)['week'] = 13, 'week starts after the export');
    });

    test('an ended arc: the Restart week is accepted (the inert case), a '
        'later week is refused', () {
      // Arc 1 closed on Day 9 (nothing logged on Day 10, the Restart day):
      // Week 2 holds Day 10, Week 3 starts after it.
      final read = _read(v5);
      expect(read.data.arcs.first.session.closedOn, isNotNull);
      // Exported long after, so that only the ended-arc rule applies.
      rejects((j) {
        j['exportedAt'] = '2026-11-30T09:00:00.000Z';
        row(j, 0, 1)['week'] = 3;
      }, 'week after the arc ended');
      expect(
        _read(_mutate(v5, (j) => j['exportedAt'] = '2026-11-30T09:00:00.000Z'))
            .data
            .arcs
            .first
            .focus
            .last
            .week,
        2,
      );
    });

    test('changedAt is never compared with the week\'s dates (WF-5)', () {
      final moved = _mutate(v5, (j) {
        row(j, 0, 0)['changedAt'] = _iso(DateTime(2026, 1, 1, 9));
        row(j, 0, 1)['changedAt'] = _iso(_day(10, 23));
      });
      expect(_read(moved).data.arcs.first.focus, hasLength(2));
    });
  });
}

Uint8List _fixture(String name) =>
    File('test/fixtures/$name.nextrep').readAsBytesSync();

String _iso(DateTime local) => local.toUtc().toIso8601String();
