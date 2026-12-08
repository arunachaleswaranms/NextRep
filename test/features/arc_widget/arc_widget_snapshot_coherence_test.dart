import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/domain/progress/arc_history.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/domain/progress/progress_repository.dart';
import 'package:nextrep/domain/reminder/hydration_planner.dart';
import 'package:nextrep/features/arc_widget/arc_widget_snapshot.dart';

import '../../support/fakes.dart';
import '../../support/pause_support.dart';

/// A progress repository that pauses after the records are read, so a test
/// can commit a change before Water's `updated_at` is read.
final class _PausingProgress implements ProgressRepository {
  _PausingProgress(this._inner);

  final ProgressRepository _inner;
  final recordsRead = Completer<void>();
  final carryOn = Completer<void>();

  @override
  Future<ArcRecords> loadArc(int sessionId) async {
    final records = await _inner.loadArc(sessionId);
    recordsRead.complete();
    await carryOn.future;
    return records;
  }

  @override
  Future<DateTime?> progressUpdatedAt(
    int sessionId,
    String habitId,
    LocalDate date,
  ) => _inner.progressUpdatedAt(sessionId, habitId, date);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Phase 13E2 review, § 7: one snapshot reads one state of the database.
/// A Water tap that commits while a snapshot is being built is either
/// wholly in it or wholly out of it: Water's value and its stamp are never
/// from different states.
void main() {
  late TestApp app;
  final day1 = LocalDate(2026, 12, 8);

  setUp(() => app = TestApp(memoryDatabase(), FakeClock(DateTime(2026))));
  tearDown(() => app.db.close());

  Future<void> tapWater() async {
    app.clock.advance(const Duration(minutes: 7));
    await app.tracking.perform(
      habitId: builtInWaterHabitId,
      action: HabitAction.increment,
      date: day1,
    );
  }

  Map<String, Object?> waterOf(Map<String, Object?> snap) =>
      ((snap['days']! as List).first as Map)['water']! as Map<String, Object?>;

  /// Builds a snapshot with [tapWater] committed between its reads of the
  /// records and of Water's stamp; returns it and the snapshots of the
  /// states before and after the tap.
  Future<(Map<String, Object?>, Map<String, Object?>, Map<String, Object?>)>
  interleaved(ArcWidgetReads? together) async {
    await startRolling(app, day1);
    await tapWater();
    final plain = ArcWidgetSnapshotService(
      sessions: app.sessions,
      progress: app.progress,
      clock: app.clock,
    );
    final before = await plain.build();
    final pausing = _PausingProgress(app.progress);
    final service = together == null
        ? ArcWidgetSnapshotService(
            sessions: app.sessions,
            progress: pausing,
            clock: app.clock,
          )
        : ArcWidgetSnapshotService(
            sessions: app.sessions,
            progress: pausing,
            clock: app.clock,
            together: together,
          );
    final built = service.build();
    await pausing.recordsRead.future;
    // From outside the build: commits now unless the build holds the
    // connection, in which case it waits for the build to finish.
    final tapped = tapWater();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    pausing.carryOn.complete();
    final snap = await built;
    await tapped;
    final after = await plain.build();
    return (snap, before, after);
  }

  test(
    'the transaction keeps Water\'s value and stamp from one state',
    () async {
      final (snap, before, after) = await interleaved(
        (reads) => app.db.transaction(reads),
      );
      expect(waterOf(before)['value'], 1);
      expect(waterOf(after)['value'], 2);
      expect(waterOf(before)['stamp'], isNot(waterOf(after)['stamp']));
      // The tap waited for the build: the snapshot is the state before it,
      // value and stamp together.
      expect(waterOf(snap), waterOf(before));
      expect(snap, before);
    },
  );

  test('without it, the same interleaving pairs the old value with the new '
      'stamp (the reviewed builder)', () async {
    final (snap, before, after) = await interleaved(null);
    expect(waterOf(snap)['value'], waterOf(before)['value']);
    expect(waterOf(snap)['stamp'], waterOf(after)['stamp']);
  });

  test(
    'the app builds its snapshots in one transaction, writing nothing',
    () async {
      await startRolling(app, day1);
      await tapWater();
      var transactions = 0;
      final service = ArcWidgetSnapshotService(
        sessions: app.sessions,
        progress: app.progress,
        clock: app.clock,
        together: (reads) {
          transactions++;
          return app.db.transaction(reads);
        },
      );
      final counts = await _rowCounts(app);
      final snap = await service.build();
      expect(transactions, 1);
      expect(snap['home'], 'active');
      expect(waterOf(snap)['value'], 1);
      expect(await _rowCounts(app), counts);
    },
  );

  test('builds and a tap running together all complete', () async {
    await startRolling(app, day1);
    final service = ArcWidgetSnapshotService(
      sessions: app.sessions,
      progress: app.progress,
      clock: app.clock,
      together: (reads) => app.db.transaction(reads),
    );
    final results = await Future.wait([
      service.build(),
      tapWater().then((_) => <String, Object?>{}),
      service.build(),
    ]);
    // All finish (no deadlock), each build wholly on one side of the
    // tap; the next build sees it.
    expect(waterOf(results.first)['value'], anyOf(0, 1));
    expect(waterOf(results.last)['value'], anyOf(0, 1));
    expect(waterOf(await service.build())['value'], 1);
  });
}

Future<Map<String, int>> _rowCounts(TestApp app) async {
  final tables = await app.db
      .customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        "AND name NOT LIKE 'sqlite_%'",
      )
      .get();
  return {
    for (final t in tables)
      t.read<String>('name'):
          (await app.db
                  .customSelect(
                    'SELECT COUNT(*) AS c FROM "${t.read<String>('name')}"',
                  )
                  .getSingle())
              .read<int>('c'),
  };
}
