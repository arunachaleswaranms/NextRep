import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Phase 13B (spec § 4.3, § 4.4, § 10; DS2, DS3, DS6): source scans that
/// keep the design system from drifting back into one-off values.
///
/// * DS2: no button sets its own size (`minimumSize`, `fixedSize`,
///   `maximumSize`); sizes come from the theme or `context.buttons`.
/// * DS3: no raw number in a spacing (`EdgeInsets`, a `SizedBox` gap), a
///   corner radius or a font size; the tokens name them.
/// * DS6: every progress indicator has a `semanticsLabel`.
///
/// Exceptions are explicit: the two areas DS3 names (the theme, and share
/// art, which is rendered to a fixed-size image), and single sites that
/// are measures or drawing geometry rather than spacing, each with its
/// reason. An exception that no longer matches anything fails, so the
/// list can't go stale.

/// The two areas DS3 names: where the tokens live, and share art.
const _exemptAreas = {
  'lib/app/theme/': 'where the tokens and the theme are defined',
  'lib/features/share/widgets/share_cards.dart':
      'share art: rendered to a fixed-size image, never scales with text',
  'lib/features/share/widgets/share_card_frame.dart':
      'share art: rendered to a fixed-size image, never scales with text',
};

typedef _Exception = ({String file, String site, String reason});

/// Single sites that are measures or geometry, not spacing.
const List<_Exception> _exceptions = [
  (
    file: 'lib/features/achievements/widgets/achievement_badge.dart',
    site: 'EdgeInsets.all(size * 0.04)',
    reason: 'badge geometry: a fraction of the badge size',
  ),
  (
    file: 'lib/features/habit_setup/confirm_start_screen.dart',
    site: 'SizedBox width: 88',
    reason: 'label column measure of the summary rows',
  ),
  (
    file: 'lib/features/habit_setup/review_setup_screen.dart',
    site: 'SizedBox width: 28',
    reason: 'measure of the habit position number column',
  ),
  (
    file: 'lib/features/habit_setup/widgets/habit_form_sheet.dart',
    site: 'SizedBox width: 96',
    reason: 'stepper value measure (scales down to fit)',
  ),
  (
    file: 'lib/features/habits/widgets/habit_edit_sheet.dart',
    site: 'SizedBox width: 96',
    reason: 'stepper value measure (scales down to fit)',
  ),
  (
    file: 'lib/features/insights/insights_screen.dart',
    site: 'SizedBox width: 36',
    reason: 'measure of the mood count column',
  ),
  (
    file: 'lib/features/insights/widgets/insight_charts.dart',
    site: 'SizedBox height: 8',
    reason: 'chart bar thickness (a drawing)',
  ),
  (
    file: 'lib/features/journey/widgets/journey_path.dart',
    site: 'SizedBox width: 3',
    reason: 'journey path geometry: milestone glyph to its title',
  ),
  (
    file: 'lib/features/sound/sound_settings_screen.dart',
    site: 'EdgeInsetsDirectional.only(start: 56, bottom: WinterSpacing.xs)',
    reason:
        "aligns the preview under the radio tile's title (ListTile "
        'geometry: 40 dp leading plus 16 dp gap)',
  ),
  (
    file: 'lib/shared/widgets/habit_icon.dart',
    site: 'SizedBox dimension: 46',
    reason: 'habit icon tile size',
  ),
  (
    file: 'lib/shared/widgets/habit_icon.dart',
    site: 'SizedBox width: 46',
    reason: 'habit icon tile size',
  ),
  (
    file: 'lib/shared/widgets/habit_icon.dart',
    site: 'SizedBox height: 46',
    reason: 'habit icon tile size',
  ),
];

final _number = RegExp(r'(?<![\w.])\d+(?:\.\d+)?(?![\w.])');

/// The source of every Dart file under lib/, comments removed.
Map<String, String> _sources() => {
  for (final file
      in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path)))
    file.path: file
        .readAsLinesSync()
        .map((line) => line.trimLeft().startsWith('//') ? '' : line)
        .map((line) => line.replaceFirst(RegExp(r'\s//\s.*$'), ''))
        .join('\n'),
};

/// The text between the parenthesis at [open] and its match.
String _arguments(String source, int open) {
  var depth = 0;
  for (var i = open; i < source.length; i++) {
    if (source[i] == '(') depth++;
    if (source[i] == ')' && --depth == 0) {
      return source.substring(open + 1, i);
    }
  }
  return source.substring(open + 1);
}

String _oneLine(String text) => text
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll('( ', '(')
    .replaceAll(', )', ')')
    .trim();

bool _hasNonZero(String text) =>
    _number.allMatches(text).any((m) => double.parse(m[0]!) != 0);

/// Every raw spacing, radius and font-size literal, as (file, site).
List<(String, String)> _rawLiterals(Map<String, String> sources) => [
  for (final MapEntry(key: file, value: source) in sources.entries) ...[
    for (final m in RegExp(
      r'EdgeInsets(?:Directional)?\.\w+\(',
    ).allMatches(source))
      if (_arguments(source, m.end - 1) case final args when _hasNonZero(args))
        (file, _oneLine('${m[0]}$args)')),
    for (final m in RegExp(r'SizedBox(?:\.square)?\(').allMatches(source))
      for (final k in RegExp(
        r'\b(height|width|dimension):\s*(\d+(?:\.\d+)?)(?![\w.])',
      ).allMatches(_arguments(source, m.end - 1)))
        if (double.parse(k[2]!) != 0) (file, 'SizedBox ${k[1]}: ${k[2]}'),
    for (final m in RegExp(
      r'(?:Border)?Radius\.circular\(\s*\d+(?:\.\d+)?',
    ).allMatches(source))
      (file, m[0]!),
    for (final m in RegExp(r'fontSize:\s*\d+(?:\.\d+)?').allMatches(source))
      (file, m[0]!),
  ],
];

bool _exempt(String file) => _exemptAreas.keys.any(file.startsWith);

void main() {
  final sources = _sources();
  final scanned = {
    for (final e in sources.entries)
      if (!_exempt(e.key)) e.key: e.value,
  };

  test('the scan reads the app (sanity)', () {
    expect(sources.length, greaterThan(100));
    expect(scanned.length, greaterThan(100));
  });

  test('DS2: no button sets its own size outside the theme', () {
    // Share art included: it has no buttons that set a size either.
    final found = [
      for (final MapEntry(key: file, value: source) in sources.entries)
        if (!file.startsWith('lib/app/theme/'))
          for (final m in RegExp(
            r'\b(minimumSize|fixedSize|maximumSize):',
          ).allMatches(source))
            '$file: ${m[0]}',
    ];
    expect(found, isEmpty, reason: 'use the theme or context.buttons');
  });

  test('DS3: no raw spacing, radius or font size outside the exceptions', () {
    final allowed = {for (final e in _exceptions) (e.file, e.site)};
    final found = _rawLiterals(scanned);
    expect(
      [
        for (final site in found)
          if (!allowed.contains(site)) '${site.$1}: ${site.$2}',
      ],
      isEmpty,
      reason: 'use WinterSpacing, WinterRadii, WinterSizes or a text role',
    );
    // No stale exception: each still names a real site.
    expect(
      [
        for (final e in _exceptions)
          if (!found.contains((e.file, e.site))) '${e.file}: ${e.site}',
      ],
      isEmpty,
      reason: 'remove exceptions that no longer match',
    );
    for (final e in _exceptions) {
      expect(e.reason, isNotEmpty);
    }
  });

  test('DS6: every progress indicator is labelled for screen readers', () {
    final found = [
      for (final MapEntry(key: file, value: source) in sources.entries)
        for (final m in RegExp(
          r'(Circular|Linear|Refresh)ProgressIndicator\(',
        ).allMatches(source))
          if (!_arguments(source, m.end - 1).contains('semanticsLabel'))
            '$file: ${m[0]}',
    ];
    expect(found, isEmpty, reason: 'give it a semanticsLabel');
  });

  test('the scan finds what it looks for (it is not vacuous)', () {
    const sample = '''
      Padding(padding: EdgeInsets.all(12), child: SizedBox(height: 7));
      BorderRadius.circular(9); TextStyle(fontSize: 13);
      Padding(padding: EdgeInsets.zero, child: SizedBox(width: 0));
      EdgeInsets.all(WinterSpacing.md);
    ''';
    expect(_rawLiterals({'sample.dart': sample}), [
      ('sample.dart', 'EdgeInsets.all(12)'),
      ('sample.dart', 'SizedBox height: 7'),
      ('sample.dart', 'BorderRadius.circular(9'),
      ('sample.dart', 'fontSize: 13'),
    ]);
  });
}
