import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../../core/errors/app_failure.dart';
import '../../core/time/local_date.dart';
import '../achievement/achievement.dart';
import '../feedback/feedback_preferences.dart';
import '../focus_guard/focus_guard_settings.dart';
import '../habit/habit.dart';
import '../habit/habit_config.dart';
import '../progress/daily_habit_progress.dart';
import '../progress/day_mode.dart';
import '../reflection/daily_reflection.dart';
import '../reminder/reminder_preferences.dart';
import '../weekly_focus/weekly_focus.dart';
import '../winter_arc/winter_arc_session.dart';
import '../xp/xp.dart';
import 'backup_document.dart';

/// The parts of the layout that differ between formats.
final class _Layout {
  const _Layout._({
    required this.version,
    required this.arcFields,
    required this.habitTypes,
    this.statuses = _v1Statuses,
  });

  /// The arc statuses of formats 1 to 3. Frozen: never change it, so an
  /// older file can never hold a status added later.
  static const _v1Statuses = [
    WinterArcStatus.setup,
    WinterArcStatus.active,
    WinterArcStatus.completed,
  ];

  static const _sharedArcFields = {
    'id',
    'status',
    'startDate',
    'endDate',
    'createdAt',
    'startedAt',
    'habits',
    'habitRevisions',
    'dayModes',
    'progress',
    'xp',
    'achievements',
    'reflections',
  };

  /// Phase 5. Frozen: never change it.
  static const v1 = _Layout._(
    version: 1,
    arcFields: _sharedArcFields,
    habitTypes: [HabitType.binary, HabitType.count, HabitType.duration],
  );

  /// Phase 6. Frozen: never change it.
  static const v2 = _Layout._(
    version: 2,
    arcFields: {..._sharedArcFields, 'kind', 'participationStartDate'},
    habitTypes: HabitType.values,
  );

  /// v1.2 (Phase 11B): arcs as in format 2, plus hydration settings and
  /// Focus Guard.
  static const v3 = _Layout._(
    version: 3,
    arcFields: {..._sharedArcFields, 'kind', 'participationStartDate'},
    habitTypes: HabitType.values,
  );

  /// The arc statuses of formats 4 and 5. Frozen: never change it.
  static const _v4Statuses = [
    WinterArcStatus.setup,
    WinterArcStatus.active,
    WinterArcStatus.completed,
    WinterArcStatus.ended,
  ];

  static const _v4ArcFields = {
    ..._sharedArcFields,
    'kind',
    'participationStartDate',
    'closedOn',
    'freezes',
  };

  /// v1.3 (Phase 12E1): format-3 arcs plus `closedOn` and `freezes`, the
  /// `ended` status, and the `feedback` settings. Released in v1.3.0:
  /// frozen, never change it.
  static const v4 = _Layout._(
    version: 4,
    arcFields: _v4ArcFields,
    habitTypes: HabitType.values,
    statuses: _v4Statuses,
  );

  /// v1.4 (Phase 13F): format-4 arcs plus a required, possibly empty
  /// `focus` list. Frozen once released.
  static const v5 = _Layout._(
    version: 5,
    arcFields: {..._v4ArcFields, 'focus'},
    habitTypes: HabitType.values,
    statuses: _v4Statuses,
  );

  static _Layout? of(int version) => switch (version) {
    1 => v1,
    2 => v2,
    3 => v3,
    4 => v4,
    5 => v5,
    _ => null,
  };

  final int version;
  final Set<String> arcFields;
  final List<HabitType> habitTypes;

  /// The arc statuses this format can hold.
  final List<WinterArcStatus> statuses;

  bool get hasArcKinds => version >= 2;

  /// Hydration settings in `reminders`, and a `focusGuard` object.
  bool get hasV12Settings => version >= 3;

  /// `closedOn` and `freezes` in every arc, and a `feedback` object.
  bool get hasLifecycle => version >= 4;

  /// A `focus` list in every arc.
  bool get hasWeeklyFocus => version >= 5;
}

/// Reads the NextRep backup file formats 1 to 5, and writes format 5.
///
/// A backup is a UTF-8 JSON object:
///
/// ```json
/// {
///   "appVersion": "1.0.0",
///   "checksum": {"algorithm": "sha256", "value": "<64 hex digits>"},
///   "data": {
///     "arcs": [...],
///     "reminders": {...} | null,
///     "focusGuard": {...} | null,
///     "feedback": {...} | null
///   },
///   "exportedAt": "2026-10-04T09:00:00.000Z",
///   "formatVersion": 5,
///   "product": "NextRep"
/// }
/// ```
///
/// Format 2 adds two fields to every arc: `kind` (`rolling92` or
/// `seasonalWinter`) and `participationStartDate` (a date, or null while
/// the arc is in setup), and allows the `timeBefore` habit type. Format 1
/// has neither field and only the binary, count and duration types.
///
/// Format 3 keeps the format-2 arcs and adds `hydrationStart`,
/// `hydrationEnd` (`HH:MM`, a valid Hydration Coach window) and
/// `hydrationMode` (`gentle`, `balanced` or `supportive`) to `reminders`,
/// and `data.focusGuard`: `{"dailyBudgetMinutes": 60, "selectedApps":
/// ["<package name>", ...]}` or null. No enabled state is written for any
/// of them. Formats 1 and 2 have no `focusGuard` field and no hydration
/// settings, and stay exactly as they were.
///
/// Format 4 keeps the format-3 layout and adds to every arc `closedOn` (a
/// date for an `ended` arc, else null) and `freezes`: `[{"frozenFrom":
/// date, "resumedOn": date | null, "requestedAt": timestamp,
/// "resumedAt": timestamp | null}, ...]`, oldest first; the status may be
/// `ended`; and `data.feedback`: `{"soundsEnabled": bool, "soundTheme":
/// "iceCrystal" | "summitSpark" | "warmEmber"}` or null. Formats 1 to 3
/// can hold none of these (their fields and statuses are fixed), and are
/// read with no freeze, no closing date and no feedback settings.
///
/// Format 5 keeps the format-4 layout and adds to every arc `focus`:
/// `[{"week": 1..13, "habitId": "water" | null, "changedAt":
/// timestamp}, ...]`, ordered by week (Weekly Focus; `null` is a cleared
/// focus). The list is required, and empty when the arc has no focus.
/// Formats 1 to 4 can't hold it and are read with no focus. Every file
/// this app writes is format 5, even with no focus anywhere: NextRep 1.3
/// and earlier refuse it as made by a newer version.
///
/// **Version dispatch.** [decode] reads `formatVersion` first and refuses
/// any version it doesn't know (a future format is never partially read).
/// A format-1 file is then checked exactly as Phase 5 checked it: same
/// checksum over the file as written, same fields, nothing more allowed.
/// Only after that is it turned into the current model, every arc as a
/// rolling 92-day arc whose participation began on its start date (null
/// while in setup). Both formats decode to the same [BackupDocument].
///
/// Field names describe the domain (`habits`, `progress`, `xp`, ...), not
/// database tables or columns, so the file doesn't change when the schema
/// does. Enum values are written by their stable persisted names.
///
/// **Checksum.** `checksum.value` is the SHA-256 of the canonical encoding
/// of every other top-level field (see [canonicalJson]). It detects
/// accidental damage (a truncated download, a flipped byte, a hand edit).
/// It is not encryption, authentication or a signature: anyone can edit a
/// backup and recompute it. The file itself is plain, unencrypted JSON.
///
/// [decode] checks, in order: size, UTF-8 JSON object, product, format
/// version, checksum, then every field's presence and type and the basic
/// value rules a domain object needs (e.g. a habit's target is positive).
/// Unknown fields are rejected rather than ignored, so nothing in a file is
/// silently dropped. Cross-record rules (references, uniqueness, dates
/// inside the arc) are checked afterwards by `BackupValidator`.
///
/// Error messages name the field and its position only, never a value.
abstract final class BackupCodec {
  /// Encodes [document] as canonical JSON with its checksum.
  static Uint8List encode(BackupDocument document) {
    final body = _documentToJson(document);
    final withChecksum = {
      ...body,
      'checksum': {
        'algorithm': BackupFormat.checksumAlgorithm,
        'value': checksumOf(body),
      },
    };
    return Uint8List.fromList(utf8.encode(canonicalJson(withChecksum)));
  }

  /// Decodes and checks a backup file. Throws [BackupFailure].
  static BackupDocument decode(Uint8List bytes) {
    if (bytes.length > BackupFormat.maxBytes) {
      throw const BackupFailure(
        BackupProblem.tooLarge,
        'Backup is over the size limit',
      );
    }
    final Object? json;
    try {
      var text = utf8.decode(bytes);
      if (text.startsWith('﻿')) text = text.substring(1);
      json = jsonDecode(text);
    } on FormatException {
      // The exception quotes the input, so it is not kept.
      throw const BackupFailure(
        BackupProblem.unreadable,
        'Backup is not UTF-8 JSON',
      );
    } on StackOverflowError {
      throw const BackupFailure(
        BackupProblem.unreadable,
        'Backup is nested too deeply',
      );
    }
    if (json is! Map<String, Object?>) {
      throw const BackupFailure(
        BackupProblem.unreadable,
        'Backup is not a JSON object',
      );
    }
    if (json['product'] != BackupFormat.product) {
      throw const BackupFailure(
        BackupProblem.notNextRep,
        'Backup product is not NextRep',
      );
    }
    final version = json['formatVersion'];
    if (version is! int) {
      throw const BackupFailure(
        BackupProblem.invalidData,
        'formatVersion is missing or not an integer',
      );
    }
    final layout = _Layout.of(version);
    if (layout == null || !BackupFormat.readableVersions.contains(version)) {
      // A future format is never partially interpreted.
      throw BackupFailure(
        BackupProblem.unsupportedVersion,
        'Unsupported backup formatVersion $version',
      );
    }
    // The checksum covers the file exactly as it was written, in its own
    // format, before anything is read or converted.
    _verifyChecksum(json);

    final root = _Obj(json, r'$');
    root.only(const {
      'product',
      'formatVersion',
      'exportedAt',
      'appVersion',
      'data',
      'checksum',
    });
    return BackupDocument(
      exportedAt: root.timestamp('exportedAt'),
      appVersion: root.string('appVersion', maxLength: 64),
      data: _dataFromJson(root.object('data'), layout),
    );
  }

  /// SHA-256 (lowercase hex) of the canonical encoding of [body].
  static String checksumOf(Map<String, Object?> body) =>
      sha256.convert(utf8.encode(canonicalJson(body))).toString();

  /// The canonical JSON encoding: object keys sorted by UTF-16 code units
  /// at every level, no insignificant whitespace, strings escaped as by
  /// `jsonEncode`. Only maps, lists, strings, integers, booleans and null
  /// are allowed (the format has no floating-point values), so the same
  /// data always encodes to the same bytes.
  static String canonicalJson(Object? value) {
    final out = StringBuffer();
    void write(Object? v) {
      switch (v) {
        case null || bool() || int() || String():
          out.write(jsonEncode(v));
        case Map<String, Object?>():
          final keys = v.keys.toList()..sort();
          out.write('{');
          for (final (i, key) in keys.indexed) {
            if (i > 0) out.write(',');
            out
              ..write(jsonEncode(key))
              ..write(':');
            write(v[key]);
          }
          out.write('}');
        case List<Object?>():
          out.write('[');
          for (final (i, item) in v.indexed) {
            if (i > 0) out.write(',');
            write(item);
          }
          out.write(']');
        default:
          throw ArgumentError('Not canonical JSON: ${v.runtimeType}');
      }
    }

    write(value);
    return out.toString();
  }

  static void _verifyChecksum(Map<String, Object?> json) {
    final checksum = json['checksum'];
    if (checksum is! Map<String, Object?> ||
        checksum.length != 2 ||
        checksum['algorithm'] != BackupFormat.checksumAlgorithm ||
        checksum['value'] is! String) {
      throw const BackupFailure(
        BackupProblem.checksumMismatch,
        'Backup checksum is missing or malformed',
      );
    }
    final body = {...json}..remove('checksum');
    final String expected;
    try {
      expected = checksumOf(body);
    } on ArgumentError {
      // E.g. a floating-point number somewhere: not something we wrote.
      throw const BackupFailure(
        BackupProblem.checksumMismatch,
        'Backup contains values outside the format',
      );
    } on StackOverflowError {
      throw const BackupFailure(
        BackupProblem.unreadable,
        'Backup is nested too deeply',
      );
    }
    if (checksum['value'] != expected) {
      throw const BackupFailure(
        BackupProblem.checksumMismatch,
        'Backup checksum does not match its contents',
      );
    }
  }

  // ---------------------------------------------------------------------
  // Writing

  static Map<String, Object?> _documentToJson(BackupDocument d) => {
    'product': BackupFormat.product,
    'formatVersion': BackupFormat.formatVersion,
    'exportedAt': _timestamp(d.exportedAt),
    'appVersion': d.appVersion,
    'data': {
      'arcs': [for (final arc in d.data.arcs) _arcToJson(arc)],
      'reminders': switch (d.data.reminders) {
        null => null,
        final r => {
          'dailyTime': _time(r.daily),
          'reflectionTime': _time(r.reflection),
          'hydrationStart': _time(r.hydrationWindow.start),
          'hydrationEnd': _time(r.hydrationWindow.end),
          'hydrationMode': r.hydrationMode.name,
        },
      },
      'focusGuard': switch (d.data.focusGuard) {
        null => null,
        final f => {
          'dailyBudgetMinutes': f.dailyBudgetMinutes,
          'selectedApps': [...f.selectedPackages],
        },
      },
      'feedback': switch (d.data.feedback) {
        null => null,
        final f => {
          'soundsEnabled': f.soundsEnabled,
          'soundTheme': f.soundTheme.name,
        },
      },
    },
  };

  static Map<String, Object?> _arcToJson(BackupArc arc) {
    final s = arc.session;
    return {
      'id': s.id,
      'kind': s.kind.name,
      'participationStartDate': s.participationStartDate?.toIsoString(),
      'status': s.status.name,
      'startDate': s.startDate.toIsoString(),
      'endDate': s.endDate.toIsoString(),
      'closedOn': s.closedOn?.toIsoString(),
      'createdAt': _timestamp(s.createdAt),
      'startedAt': _optTimestamp(s.startedAt),
      'freezes': [
        for (final f in s.freezes)
          {
            'frozenFrom': f.frozenFrom.toIsoString(),
            'resumedOn': f.resumedOn?.toIsoString(),
            'requestedAt': _timestamp(f.requestedAt),
            'resumedAt': _optTimestamp(f.resumedAt),
          },
      ],
      'habits': [
        for (final h in arc.habits)
          {
            'id': h.id,
            'title': h.title,
            'type': h.type.name,
            'target': h.target,
            'minimumTarget': h.minimumTarget,
            'unit': h.unit,
            'icon': h.iconKey,
            'enabled': h.enabled,
            'sortOrder': h.sortOrder,
            'createdAt': _timestamp(h.createdAt),
          },
      ],
      'habitRevisions': [
        for (final r in arc.revisions)
          {
            'habitId': r.habitId,
            'effectiveFrom': r.effectiveFrom.toIsoString(),
            'target': r.config.target,
            'minimumTarget': r.config.minimumTarget,
            'enabled': r.config.enabled,
            'createdAt': _timestamp(r.createdAt),
          },
      ],
      'dayModes': [
        for (final m in arc.dayModes)
          {
            'date': m.date.toIsoString(),
            'mode': m.mode.name,
            'changedAt': _timestamp(m.changedAt),
          },
      ],
      'progress': [
        for (final p in arc.progress)
          {
            'habitId': p.progress.habitId,
            'date': p.progress.date.toIsoString(),
            'value': p.progress.currentValue,
            'completed': p.progress.completed,
            'completedAt': _optTimestamp(p.progress.completedAt),
            'updatedAt': _timestamp(p.updatedAt),
          },
      ],
      'xp': [
        for (final x in arc.xp)
          {
            'sourceKey': x.sourceKey,
            'reason': x.reason.name,
            'amount': x.amount,
            'habitId': x.habitId,
            'date': x.date.toIsoString(),
            'createdAt': _timestamp(x.awardedAt),
          },
      ],
      'achievements': [
        for (final a in arc.achievements)
          {
            'key': a.key.id,
            'earnedOn': a.unlockedOn.toIsoString(),
            'unlockedAt': _timestamp(a.unlockedAt),
          },
      ],
      'reflections': [
        for (final r in arc.reflections)
          {
            'date': r.date.toIsoString(),
            'mood': r.mood?.key,
            'win': r.win,
            'improvement': r.improvement,
            'createdAt': _timestamp(r.createdAt),
            'updatedAt': _timestamp(r.updatedAt),
          },
      ],
      'focus': [
        for (final f in [...arc.focus]..sort((a, b) => a.week - b.week))
          {
            'week': f.week,
            'habitId': f.habitId,
            'changedAt': _timestamp(f.changedAt),
          },
      ],
    };
  }

  static String _timestamp(DateTime t) => t.toUtc().toIso8601String();

  static String? _optTimestamp(DateTime? t) => t == null ? null : _timestamp(t);

  static String _time(ReminderTime t) => t.toString();

  // ---------------------------------------------------------------------
  // Reading

  static BackupData _dataFromJson(_Obj data, _Layout layout) {
    final v12 = layout.hasV12Settings;
    final v13 = layout.hasLifecycle;
    data.only({
      'arcs',
      'reminders',
      if (v12) 'focusGuard',
      if (v13) 'feedback',
    });
    return BackupData(
      // Formats 1–3 say nothing about feedback: the device keeps its own.
      includesFeedback: v13,
      feedback: switch (v13 ? data.optObject('feedback') : null) {
        null => null,
        final f => () {
          f.only(const {'soundsEnabled', 'soundTheme'});
          return FeedbackPreferences(
            soundsEnabled: f.boolean('soundsEnabled'),
            soundTheme: f.choice(
              'soundTheme',
              SoundTheme.values,
              (v) => v.name,
            ),
          );
        }(),
      },
      arcs: [for (final arc in data.objects('arcs')) _arcFromJson(arc, layout)],
      reminders: switch (data.optObject('reminders')) {
        null => null,
        final r => _remindersFromJson(r, layout),
      },
      focusGuard: switch (v12 ? data.optObject('focusGuard') : null) {
        null => null,
        final f => () {
          f.only(const {'dailyBudgetMinutes', 'selectedApps'});
          return BackupFocusGuard(
            dailyBudgetMinutes: f.integer(
              'dailyBudgetMinutes',
              min: FocusGuardRules.minDailyBudgetMinutes,
              max: FocusGuardRules.maxDailyBudgetMinutes,
            ),
            // Well-formed, unique and few enough: checked by the validator.
            selectedPackages: f.strings(
              'selectedApps',
              maxLength: FocusGuardRules.maxPackageNameLength,
            ),
          );
        }(),
      },
    );
  }

  static BackupReminderTimes _remindersFromJson(_Obj r, _Layout layout) {
    if (!layout.hasV12Settings) {
      r.only(const {'dailyTime', 'reflectionTime'});
      return BackupReminderTimes(
        daily: r.time('dailyTime'),
        reflection: r.time('reflectionTime'),
      );
    }
    r.only(const {
      'dailyTime',
      'reflectionTime',
      'hydrationStart',
      'hydrationEnd',
      'hydrationMode',
    });
    final window = HydrationWindow.tryCreate(
      r.time('hydrationStart'),
      r.time('hydrationEnd'),
    );
    if (window == null) {
      throw BackupFailure(
        BackupProblem.invalidData,
        '${r.path}.hydrationEnd: not a valid Hydration Coach window',
      );
    }
    return BackupReminderTimes(
      daily: r.time('dailyTime'),
      reflection: r.time('reflectionTime'),
      hydrationWindow: window,
      hydrationMode: r.choice(
        'hydrationMode',
        HydrationMode.values,
        (v) => v.name,
      ),
    );
  }

  static BackupArc _arcFromJson(_Obj o, _Layout layout) {
    o.only(layout.arcFields);
    final id = o.integer('id', min: 1);
    final status = o.choice('status', layout.statuses, (v) => v.name);
    final startDate = o.date('startDate');
    final ArcKind kind;
    final LocalDate? joined;
    if (layout.hasArcKinds) {
      kind = o.choice('kind', ArcKind.values, (v) => v.name);
      joined = o.optDate('participationStartDate');
    } else {
      // Format 1 only knew rolling arcs, joined on their start date.
      kind = ArcKind.rolling92;
      joined = status == WinterArcStatus.setup ? null : startDate;
    }
    // Ordering, overlaps and dates are checked by the validator.
    final freezes = layout.hasLifecycle
        ? [
            for (final f in o.objects('freezes'))
              () {
                f.only(const {
                  'frozenFrom',
                  'resumedOn',
                  'requestedAt',
                  'resumedAt',
                });
                return ArcFreeze(
                  frozenFrom: f.date('frozenFrom'),
                  resumedOn: f.optDate('resumedOn'),
                  requestedAt: f.timestamp('requestedAt'),
                  resumedAt: f.optTimestamp('resumedAt'),
                );
              }(),
          ]
        : const <ArcFreeze>[];
    return BackupArc(
      session: WinterArcSession(
        id: id,
        kind: kind,
        startDate: startDate,
        endDate: o.date('endDate'),
        status: status,
        createdAt: o.timestamp('createdAt'),
        startedAt: o.optTimestamp('startedAt'),
        participationStartDate: joined,
        freezes: List.unmodifiable(freezes),
        closedOn: layout.hasLifecycle ? o.optDate('closedOn') : null,
      ),
      habits: [for (final h in o.objects('habits')) _habitFromJson(h, layout)],
      revisions: [
        for (final r in o.objects('habitRevisions')) _revisionFromJson(r),
      ],
      dayModes: [
        for (final m in o.objects('dayModes'))
          () {
            m.only(const {'date', 'mode', 'changedAt'});
            return BackupDayMode(
              date: m.date('date'),
              mode: m.choice('mode', DayMode.values, (v) => v.name),
              changedAt: m.timestamp('changedAt'),
            );
          }(),
      ],
      progress: [
        for (final p in o.objects('progress'))
          () {
            p.only(const {
              'habitId',
              'date',
              'value',
              'completed',
              'completedAt',
              'updatedAt',
            });
            return BackupProgress(
              progress: DailyHabitProgress(
                habitId: p.string('habitId', maxLength: _maxIdLength),
                date: p.date('date'),
                currentValue: p.integer('value', min: 0, max: _maxValue),
                completed: p.boolean('completed'),
                completedAt: p.optTimestamp('completedAt'),
              ),
              updatedAt: p.timestamp('updatedAt'),
            );
          }(),
      ],
      xp: [
        for (final x in o.objects('xp'))
          () {
            x.only(const {
              'sourceKey',
              'reason',
              'amount',
              'habitId',
              'date',
              'createdAt',
            });
            return XpAward(
              sourceKey: x.string('sourceKey', maxLength: 200),
              reason: x.choice('reason', XpReason.values, (v) => v.name),
              amount: x.integer('amount', min: 1, max: 1000),
              habitId: x.optString('habitId', maxLength: _maxIdLength),
              date: x.date('date'),
              awardedAt: x.timestamp('createdAt'),
            );
          }(),
      ],
      achievements: [
        for (final a in o.objects('achievements'))
          () {
            a.only(const {'key', 'earnedOn', 'unlockedAt'});
            return AchievementUnlock(
              key: a.choice('key', AchievementKey.values, (v) => v.id),
              unlockedOn: a.date('earnedOn'),
              unlockedAt: a.timestamp('unlockedAt'),
            );
          }(),
      ],
      // Uniqueness, habits and dates are checked by the validator.
      focus: layout.hasWeeklyFocus
          ? [
              for (final f in o.objects('focus'))
                () {
                  f.only(const {'week', 'habitId', 'changedAt'});
                  return WeeklyFocus(
                    week: f.integer('week', min: 1, max: 13),
                    habitId: f.optString('habitId', maxLength: _maxIdLength),
                    changedAt: f.timestamp('changedAt'),
                  );
                }(),
            ]
          : const <WeeklyFocus>[],
      reflections: [
        for (final r in o.objects('reflections'))
          () {
            r.only(const {
              'date',
              'mood',
              'win',
              'improvement',
              'createdAt',
              'updatedAt',
            });
            return DailyReflection(
              sessionId: id,
              date: r.date('date'),
              mood: r.optChoice('mood', Mood.values, (v) => v.key),
              // Length (in characters) and emptiness are checked by the
              // validator, with the Journal's own rules. This bound only
              // keeps absurd values out: one character can take dozens of
              // UTF-16 units (e.g. a family emoji with skin tones).
              win: r.optString('win', maxLength: _maxReflectionUnits),
              improvement: r.optString(
                'improvement',
                maxLength: _maxReflectionUnits,
              ),
              createdAt: r.timestamp('createdAt'),
              updatedAt: r.timestamp('updatedAt'),
            );
          }(),
      ],
    );
  }

  static Habit _habitFromJson(_Obj h, _Layout layout) {
    h.only(const {
      'id',
      'title',
      'type',
      'target',
      'minimumTarget',
      'unit',
      'icon',
      'enabled',
      'sortOrder',
      'createdAt',
    });
    final type = h.choice('type', layout.habitTypes, (v) => v.name);
    final config = _config(h, type);
    return Habit(
      id: h.string('id', maxLength: _maxIdLength),
      title: h.string('title', maxLength: 200),
      type: type,
      target: config.target,
      minimumTarget: config.minimumTarget,
      unit: h.optString('unit', maxLength: 32),
      iconKey: h.string('icon', maxLength: _maxIdLength),
      enabled: config.enabled,
      sortOrder: h.integer('sortOrder', min: 0, max: 9999),
      createdAt: h.timestamp('createdAt'),
    );
  }

  static HabitRevision _revisionFromJson(_Obj r) {
    r.only(const {
      'habitId',
      'effectiveFrom',
      'target',
      'minimumTarget',
      'enabled',
      'createdAt',
    });
    return HabitRevision(
      habitId: r.string('habitId', maxLength: _maxIdLength),
      effectiveFrom: r.date('effectiveFrom'),
      // The habit's type is checked against it by the validator.
      config: _config(r, null),
      createdAt: r.timestamp('createdAt'),
    );
  }

  /// A target and minimum within `1..target`, as every stored habit
  /// configuration has (the database enforces the same with CHECKs).
  static HabitConfig _config(_Obj o, HabitType? type) {
    final target = o.integer('target', min: 1, max: _maxValue);
    final minimum = o.integer('minimumTarget', min: 1, max: target);
    if (type == HabitType.binary && target != 1) {
      throw BackupFailure(
        BackupProblem.invalidData,
        '${o.path}.target: a done / not done habit has target 1',
      );
    }
    if (type == HabitType.timeBefore &&
        (!NightTime.isValidValue(target) || minimum != target)) {
      throw BackupFailure(
        BackupProblem.invalidData,
        '${o.path}.target: not a valid clock-time target',
      );
    }
    return HabitConfig(
      target: target,
      minimumTarget: minimum,
      enabled: o.boolean('enabled'),
    );
  }

  static const _maxIdLength = 64;
  static const _maxReflectionUnits = ReflectionRules.maxTextLength * 64;
  static const _maxValue = 100000;
}

/// A JSON object being read, with its position for error messages.
final class _Obj {
  _Obj(this._map, this.path);

  final Map<String, Object?> _map;
  final String path;

  static final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  static final _timestampPattern = RegExp(
    r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d{1,6})?Z$',
  );
  static final _timePattern = RegExp(r'^(\d{2}):(\d{2})$');

  Never _fail(String key, String problem) =>
      throw BackupFailure(BackupProblem.invalidData, '$path.$key: $problem');

  /// Rejects any field not in [keys], and any missing one.
  void only(Set<String> keys) {
    for (final key in _map.keys) {
      // The name comes from the file, so it isn't repeated in the message.
      if (!keys.contains(key)) {
        throw BackupFailure(BackupProblem.invalidData, '$path: unknown field');
      }
    }
    for (final key in keys) {
      if (!_map.containsKey(key)) _fail(key, 'missing field');
    }
  }

  Object? _value(String key) {
    if (!_map.containsKey(key)) _fail(key, 'missing field');
    return _map[key];
  }

  String string(String key, {required int maxLength}) =>
      optString(key, maxLength: maxLength) ?? _fail(key, 'expected text');

  String? optString(String key, {required int maxLength}) {
    final v = _value(key);
    if (v == null) return null;
    if (v is! String || v.isEmpty) _fail(key, 'expected non-empty text');
    if (v.length > maxLength) _fail(key, 'text too long');
    return v;
  }

  int integer(String key, {int? min, int? max}) {
    final v = _value(key);
    if (v is! int) _fail(key, 'expected an integer');
    if ((min != null && v < min) || (max != null && v > max)) {
      _fail(key, 'integer out of range');
    }
    return v;
  }

  bool boolean(String key) {
    final v = _value(key);
    if (v is! bool) _fail(key, 'expected true or false');
    return v;
  }

  LocalDate date(String key) =>
      optDate(key) ?? _fail(key, 'expected a YYYY-MM-DD date');

  LocalDate? optDate(String key) {
    final v = _value(key);
    if (v == null) return null;
    if (v is! String || !_datePattern.hasMatch(v)) {
      _fail(key, 'expected a YYYY-MM-DD date');
    }
    try {
      return LocalDate.parse(v);
    } on ArgumentError {
      _fail(key, 'not a calendar date');
    }
  }

  DateTime timestamp(String key) =>
      optTimestamp(key) ?? _fail(key, 'expected a timestamp');

  /// An ISO-8601 UTC instant, returned in local time like every timestamp
  /// the app reads from storage.
  DateTime? optTimestamp(String key) {
    final v = _value(key);
    if (v == null) return null;
    if (v is! String || !_timestampPattern.hasMatch(v)) {
      _fail(key, 'expected an ISO-8601 UTC timestamp');
    }
    final parsed = DateTime.tryParse(v);
    if (parsed == null || parsed.year < 2000) _fail(key, 'not a valid time');
    return parsed.toLocal();
  }

  ReminderTime time(String key) {
    final v = _value(key);
    final match = v is String ? _timePattern.firstMatch(v) : null;
    if (match == null) _fail(key, 'expected HH:MM');
    final hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    if (hour > 23 || minute > 59) _fail(key, 'not a time of day');
    return ReminderTime(hour, minute);
  }

  /// The value of [values] whose [name] is the field's text.
  T choice<T>(String key, List<T> values, String Function(T) name) =>
      optChoice(key, values, name) ?? _fail(key, 'expected a value');

  T? optChoice<T>(String key, List<T> values, String Function(T) name) {
    final v = _value(key);
    if (v == null) return null;
    if (v is String) {
      for (final value in values) {
        if (name(value) == v) return value;
      }
    }
    _fail(key, 'unknown value');
  }

  _Obj object(String key) => optObject(key) ?? _fail(key, 'expected an object');

  _Obj? optObject(String key) {
    final v = _value(key);
    if (v == null) return null;
    if (v is! Map<String, Object?>) _fail(key, 'expected an object');
    return _Obj(v, '$path.$key');
  }

  /// A list of non-empty strings of at most [maxLength] UTF-16 units.
  List<String> strings(String key, {required int maxLength}) {
    final v = _value(key);
    if (v is! List<Object?>) _fail(key, 'expected a list');
    return [
      for (final (i, item) in v.indexed)
        if (item is String && item.isNotEmpty && item.length <= maxLength)
          item
        else
          _fail('$key[$i]', 'expected non-empty text'),
    ];
  }

  List<_Obj> objects(String key) {
    final v = _value(key);
    if (v is! List<Object?>) _fail(key, 'expected a list');
    return [
      for (final (i, item) in v.indexed)
        if (item is Map<String, Object?>)
          _Obj(item, '$path.$key[$i]')
        else
          _fail('$key[$i]', 'expected an object'),
    ];
  }
}
