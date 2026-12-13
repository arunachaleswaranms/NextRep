import 'package:drift/drift.dart';

import '../core/database/app_database.dart';
import '../core/errors/app_failure.dart';
import '../domain/weekly_focus/weekly_focus.dart';
import '../domain/weekly_focus/weekly_focus_repository.dart';
import 'drift_arc_activity_repository.dart';
import 'drift_winter_arc_repository.dart';
import 'habit_mapping.dart';
import 'persistence_guard.dart';

/// [WeeklyFocusRepository] over the app's database (`weekly_focus`,
/// schema v8).
final class DriftWeeklyFocusRepository implements WeeklyFocusRepository {
  const DriftWeeklyFocusRepository(this._db);

  final AppDatabase _db;

  @override
  Future<List<WeeklyFocus>> focusOf(int sessionId) => guardPersistence(
    'load weekly focus of session $sessionId',
    () => queryWeeklyFocus(_db, sessionId),
  );

  @override
  Future<WeeklyFocusChange> change(
    int sessionId,
    WeeklyFocusChange Function(WeeklyFocusFacts facts) decide,
  ) => guardPersistence(
    'change weekly focus of session $sessionId',
    () => _db.transaction(() async {
      final session = await DriftWinterArcRepository(_db)
          .sessionById(sessionId);
      if (session == null) {
        throw DomainFailure(
          DomainRule.sessionNotFound,
          'No session $sessionId',
        );
      }
      final decision = decide(
        WeeklyFocusFacts(
          session: session,
          habits: await loadHabitHistory(_db, sessionId),
          focus: await queryWeeklyFocus(_db, sessionId),
          lastActivityDate: await queryLastActivityDate(_db, sessionId),
          latestRecordedAt: await queryLatestRecordedInstant(_db, sessionId),
        ),
      );
      if (decision case WriteWeeklyFocus(:final focus)) {
        await _db
            .into(_db.weeklyFocuses)
            .insertOnConflictUpdate(
              WeeklyFocusesCompanion.insert(
                sessionId: sessionId,
                weekNumber: focus.week,
                habitId: Value(focus.habitId),
                changedAt: focus.changedAt,
              ),
            );
        // Read back: exactly the decision, or roll the write back.
        final stored = await queryWeeklyFocus(_db, sessionId);
        if (!stored.contains(focus)) {
          throw StateError('The stored focus differs from the change');
        }
      }
      return decision;
    }),
  );
}

/// Every focus row of session [sessionId], chosen and cleared, by week.
/// Read-only; inside a transaction it reads that transaction's view.
Future<List<WeeklyFocus>> queryWeeklyFocus(
  AppDatabase db,
  int sessionId,
) async {
  final rows =
      await (db.select(db.weeklyFocuses)
            ..where((f) => f.sessionId.equals(sessionId))
            ..orderBy([(f) => OrderingTerm.asc(f.weekNumber)]))
          .get();
  return [for (final row in rows) weeklyFocusFromRow(row)];
}

/// A stored focus row as the domain model.
WeeklyFocus weeklyFocusFromRow(WeeklyFocusRow row) => WeeklyFocus(
  week: row.weekNumber,
  habitId: row.habitId,
  changedAt: row.changedAt,
);
