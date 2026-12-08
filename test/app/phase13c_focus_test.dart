import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/app/theme/winter_tokens.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/features/celebration/celebration_cards.dart';
import 'package:nextrep/features/journey/widgets/calendar_day_cell.dart';
import 'package:nextrep/features/journey/widgets/journey_day_style.dart';
import 'package:nextrep/features/journey/widgets/journey_marker.dart';
import 'package:nextrep/shared/widgets/settings_rows.dart';

import '../support/a11y.dart';
import '../support/arcs.dart';
import '../support/fakes.dart';
import '../support/pause_support.dart';
import '../support/review_app.dart';
import '../support/review_db.dart';
import '../support/ui.dart';

/// Phase 13C, R1–R5 (docs/PHASE_13B.md § 18; spec § 10 X2): the keyboard
/// focus the 13B review found missing or too faint on core screens is now
/// a visible ring, and the Journey's neutral markers have a meaningful edge.
///
/// Measured on rendered pixels of the whole app (menus and sheets
/// included), at 3×: each control is drawn unfocused and then focused with
/// a keyboard in use, and the pixels focus changes strongly inside the
/// control are counted. Material's own focus tint (12 % white) changes a
/// pixel by about 30 per channel; the ring (`textPrimary`, 2 dp) by far
/// more. The 13D settings-screen list tiles are not here (13D moves them to
/// the settings rows, which ring; `control_contrast_test.dart` pins the
/// gap).

final _shot = GlobalKey();
final _day1 = LocalDate(2028, 1, 5);
LocalDate _d(int n) => _day1.addDays(n - 1);

/// A pixel changed by at least this much in some channel.
const _strong = 80;

/// Pixels (at 3×) a ring adds at the least: a 2 dp ring around even a
/// 26 dp target is several hundred.
const _ringPixels = 150;

class _Image {
  _Image(this.data, this.width, this.height);
  final ByteData data;
  final int width;
  final int height;

  int _at(int x, int y) {
    final i = (y * width + x) * 4;
    return data.getUint8(i) << 16 |
        data.getUint8(i + 1) << 8 |
        data.getUint8(i + 2);
  }

  Color colorAt(Offset logical) {
    final x = (logical.dx * 3).round().clamp(0, width - 1);
    final y = (logical.dy * 3).round().clamp(0, height - 1);
    final rgb = _at(x, y);
    return Color(0xFF000000 | rgb);
  }

  /// Pixels inside [logical] that differ strongly from [other].
  int changed(_Image other, Rect logical) {
    final r = Rect.fromLTRB(
      (logical.left * 3).clamp(0, width.toDouble()),
      (logical.top * 3).clamp(0, height.toDouble()),
      (logical.right * 3).clamp(0, width.toDouble()),
      (logical.bottom * 3).clamp(0, height.toDouble()),
    );
    var n = 0;
    for (var y = r.top.toInt(); y < r.bottom.toInt(); y++) {
      for (var x = r.left.toInt(); x < r.right.toInt(); x++) {
        final a = _at(x, y), b = other._at(x, y);
        if (((a >> 16) - (b >> 16)).abs() >= _strong ||
            ((a >> 8 & 0xFF) - (b >> 8 & 0xFF)).abs() >= _strong ||
            ((a & 0xFF) - (b & 0xFF)).abs() >= _strong) {
          n++;
        }
      }
    }
    return n;
  }
}

Future<_Image> _capture(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_shot),
  );
  final image = (await tester.runAsync(() => boundary.toImage(pixelRatio: 3)))!;
  final data = (await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
  ))!;
  final result = _Image(data, image.width, image.height);
  image.dispose();
  return result;
}

/// The focus node of the first focusable control in [control].
FocusNode _nodeIn(WidgetTester tester, Finder control) {
  final focus = find
      .descendant(of: control, matching: find.byType(Focus), matchRoot: true)
      .first;
  // Focus builds an InheritedNotifier of its node; read the node from it
  // without registering a dependency (Focus.of from the test would make the
  // scope depend on itself).
  FocusNode? node;
  tester
      .element(focus)
      .visitChildElements(
        (e) => node ??= (e.widget as InheritedNotifier<FocusNode>).notifier,
      );
  return node!;
}

Finder _semantics(bool Function(String label) test) => find.byWidgetPredicate(
  (w) => w is Semantics && test(w.properties.label ?? ''),
);

Future<TestApp> _app() async {
  final db = memoryDatabase();
  addTearDown(db.close);
  return TestApp(db, FakeClock(DateTime(2027, 7, 1)));
}

Future<void> _launch(WidgetTester tester, TestApp app, String route) async {
  await tester.pumpWidget(
    RepaintBoundary(key: _shot, child: reviewApp(app.db, app.clock, route)),
  );
  await tester.pumpAndSettle();
  await clearCelebrations(tester);
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}

/// Focuses the control at [target] with a keyboard in use and returns how
/// many pixels focus changed strongly in it (with room for a ring drawn
/// just outside it). [settle] false for a control that is animating.
/// Where every text on screen is laid out. Focus must move none of them:
/// a ring laid out as padding (a ListTile's shape, a Container's border)
/// would grow its control and push the controls after it.
List<Rect> _textRects() => [
  for (final e in find.byType(RichText).evaluate())
    if (e.renderObject case final RenderBox box when box.hasSize)
      box.localToGlobal(Offset.zero) & box.size,
];

Future<int> _focusChanges(
  WidgetTester tester,
  Finder target, {
  bool settle = true,
}) async {
  final rect = tester.getRect(target).inflate(3);
  final idle = await _capture(tester);
  final idleTexts = _textRects();
  _nodeIn(tester, target).requestFocus();
  if (settle) {
    await tester.pumpAndSettle();
    expect(_textRects(), idleTexts, reason: 'focus on $target moved text');
  } else {
    // Still animating in: its text moves anyway.
    await tester.pump(const Duration(milliseconds: 50));
  }
  final focused = await _capture(tester);
  return focused.changed(idle, rect);
}

/// [_focusChanges] for several areas at once: the focused control's and
/// its neighbours'.
Future<List<int>> _focusChangesIn(
  WidgetTester tester,
  Finder target,
  List<Finder> areas,
) async {
  final rects = [for (final a in areas) tester.getRect(a).inflate(3)];
  final idle = await _capture(tester);
  final idleTexts = _textRects();
  _nodeIn(tester, target).requestFocus();
  await tester.pumpAndSettle();
  expect(_textRects(), idleTexts, reason: 'focus on $target moved text');
  final focused = await _capture(tester);
  return [for (final r in rects) focused.changed(idle, r)];
}

void main() {
  setUp(() {
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
  });
  tearDown(() {
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic;
  });

  /// R1 and R2: each control, opened where the app shows it.
  final cases = <String, Future<Finder> Function(WidgetTester, TestApp)>{
    'R1 Today More menu row': (tester, app) async {
      await startRolling(app, _day1);
      await _launch(tester, app, AppRoutes.today);
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      return find
          .ancestor(
            of: find.text('Share progress'),
            matching: find.byWidgetPredicate((w) => w is PopupMenuItem),
          )
          .first;
    },
    // Phase 13D: the gear opens the Settings hub, whose rows replaced the
    // interim menu's.
    'R1 Settings hub row (Reminders)': (tester, app) async {
      await startRolling(app, _day1);
      await _launch(tester, app, AppRoutes.today);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      return find
          .ancestor(
            of: find.text('Reminders'),
            matching: find.byType(SettingsNavRow),
          )
          .first;
    },
    'R1 Habit Setup options menu row (Remove)': (tester, app) async {
      at(app, _day1);
      await app.winterArc.beginSetup();
      await _launch(tester, app, AppRoutes.habitSetup);
      await tapShown(tester, find.byTooltip('Options for Water Intake'));
      return find
          .ancestor(
            of: find.text('Remove'),
            matching: find.byWidgetPredicate((w) => w is PopupMenuItem),
          )
          .first;
    },
    'R1 Summary menu row (Delete Arc)': (tester, app) async {
      final arc = await runFirstArc(app, start: DateTime(2027, 7, 1));
      await _launch(tester, app, AppRoutes.arc(arc.id));
      await tapShown(tester, find.byTooltip('Arc options'));
      return find
          .ancestor(
            of: find.text('Delete Arc'),
            matching: find.byWidgetPredicate((w) => w is PopupMenuItem),
          )
          .first;
    },
    'R1 Restart: keep / delete choice tile': (tester, app) async {
      final arc = await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(3));
      at(app, _d(4));
      await _launch(tester, app, AppRoutes.restartArc(arc.id));
      final tile = find.ancestor(
        of: find.text('Keep my old Arc in Arc History'),
        matching: find.byWidgetPredicate((w) => w is RadioListTile),
      );
      await showIn(tester, tile);
      return tile;
    },
    'R1 Share choice tile': (tester, app) async {
      await startRolling(app, _day1);
      await _launch(tester, app, AppRoutes.today);
      await chooseFromTodayMore(tester, 'Share progress');
      return find.ancestor(
        of: find.text("Today's Progress"),
        matching: find.byType(ListTile),
      );
    },
    'R1 Share preview privacy switch': (tester, app) async {
      await startRolling(app, _day1);
      await _launch(tester, app, AppRoutes.today);
      await chooseFromTodayMore(tester, 'Share progress');
      await tester.tap(find.text("Today's Progress"));
      await tester.pumpAndSettle();
      final tile = find.ancestor(
        of: find.text('Show habit names'),
        matching: find.byType(SwitchListTile),
      );
      await showIn(tester, tile);
      return tile;
    },
    'R1 habit edit sheet: goal time tile': (tester, app) async {
      at(app, _day1);
      await app.winterArc.beginSetup();
      await app.winterArc.setHabitEnabled('sleep_before', enabled: true);
      await app.winterArc.startWinterArc();
      await _launch(tester, app, AppRoutes.habits);
      await tapShown(tester, find.text('Sleep Before Target'));
      return _semantics((l) => l.startsWith('Goal time, before'));
    },
    'R1 habit form: goal time tile': (tester, app) async {
      at(app, _day1);
      await app.winterArc.beginSetup();
      await _launch(tester, app, AppRoutes.habitSetup);
      await tapShown(tester, find.text('Add Habit'));
      await tester.tap(find.text('Create your own'));
      await tester.pumpAndSettle();
      await tapShown(tester, find.text('Before a time'));
      final tile = _semantics((l) => l.startsWith('Goal time, before'));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      return tile;
    },
    'R2 habit form: icon cell': (tester, app) async {
      at(app, _day1);
      await app.winterArc.beginSetup();
      await _launch(tester, app, AppRoutes.habitSetup);
      await tapShown(tester, find.text('Add Habit'));
      await tester.tap(find.text('Create your own'));
      await tester.pumpAndSettle();
      final cell = _semantics((l) => l.startsWith('Icon ')).first;
      await tester.ensureVisible(cell);
      await tester.pumpAndSettle();
      return cell;
    },
    'R2 Journal: mood choice': (tester, app) async {
      await startRolling(app, _day1);
      await _launch(tester, app, AppRoutes.journal);
      final mood = _semantics((l) => l.startsWith('Mood: ')).first;
      await showIn(tester, mood);
      return mood;
    },
    'R2 Journey marker': (tester, app) async {
      await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(3));
      at(app, _d(4));
      await _launch(tester, app, AppRoutes.journey);
      final marker = find.byWidgetPredicate(
        (w) => w is JourneyMarker && w.day.dayNumber == 3,
      );
      await tester.ensureVisible(marker);
      await tester.pumpAndSettle();
      return marker;
    },
    'R2 Calendar day cell': (tester, app) async {
      await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(3));
      at(app, _d(4));
      await _launch(tester, app, AppRoutes.journey);
      await tester.tap(find.text('Calendar'));
      await tester.pumpAndSettle();
      final cell = find.byType(CalendarDayCell).first;
      await tester.ensureVisible(cell);
      await tester.pumpAndSettle();
      return cell;
    },
    'R2 Weekly Review day cell': (tester, app) async {
      await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(3));
      at(app, _d(4));
      await _launch(tester, app, AppRoutes.activeReview(1));
      final cell = _semantics((l) => l.startsWith('Day 2')).first;
      await showIn(tester, cell);
      return cell;
    },
  };

  for (final MapEntry(key: name, value: open) in cases.entries) {
    testWidgets('$name: keyboard focus draws a ring', (tester) async {
      tester.view
        ..physicalSize = const Size(1080, 2400)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final app = await _app();
      final control = await open(tester, app);
      expect(control, findsOneWidget, reason: name);
      final changed = await _focusChanges(tester, control);
      expect(
        changed,
        greaterThanOrEqualTo(_ringPixels),
        reason: '$name: $changed pixels changed with focus',
      );
      await _close(tester);
    });
  }

  testWidgets('R2 celebration card: keyboard focus draws a ring while it '
      'is shown', (tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final app = await _app();
    await startRolling(app, _day1);
    for (final id in ['workout', 'water', 'learning']) {
      await completeHabit(app, id);
    }
    await _launch(tester, app, AppRoutes.today);
    await reveal(tester, find.byTooltip('Complete No Junk Food'));
    await tester.tap(find.byTooltip('Complete No Junk Food'));
    await tester.pump(const Duration(milliseconds: 600));
    final card = find.byType(CelebrationCard).first;
    expect(card, findsOneWidget);
    final changed = await _focusChanges(tester, card, settle: false);
    expect(changed, greaterThanOrEqualTo(_ringPixels));
    await clearCelebrations(tester);
    await _close(tester);
  });

  testWidgets('R3: each of the four tabs shows its own focus ring', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final app = await _app();
    await startRolling(app, _day1);
    await _launch(tester, app, AppRoutes.today);
    Finder tab(String label) => find
        .ancestor(
          of: find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(label),
          ),
          matching: find.byType(NavigationDestination),
        )
        .first;
    const labels = ['Today', 'Journey', 'Journal', 'History'];
    for (final label in labels) {
      final counts = await _focusChangesIn(tester, tab(label), [
        for (final l in labels) tab(l),
      ]);
      for (final (i, other) in labels.indexed) {
        if (other == label) {
          expect(
            counts[i],
            greaterThanOrEqualTo(_ringPixels),
            reason: '$label is ringed',
          );
        } else {
          expect(counts[i], lessThan(_ringPixels ~/ 3), reason: other);
        }
      }
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
    }
    await _close(tester);
  });

  testWidgets('R4: the focused Path / Calendar segment, not the whole '
      'control, is ringed; selection is unchanged', (tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final app = await _app();
    await startRolling(app, _day1);
    await _launch(tester, app, AppRoutes.journey);
    Finder seg(String label) => find
        .ancestor(
          of: find.text(label),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        )
        .first;
    expect(find.text('Path'), findsOneWidget);
    for (final (focused, other) in [
      ('Calendar', 'Path'),
      ('Path', 'Calendar'),
    ]) {
      final counts = await _focusChangesIn(tester, seg(focused), [
        seg(focused),
        seg(other),
      ]);
      expect(counts[0], greaterThanOrEqualTo(_ringPixels), reason: focused);
      expect(counts[1], lessThan(_ringPixels ~/ 3), reason: other);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
    }
    // Focus alone never switches the view: still the Path.
    expect(find.byType(JourneyMarker), findsWidgets);
    await _close(tester);
  });

  testWidgets('R5: a neutral (upcoming) marker\'s edge is at least 3:1 '
      'against its disc, as drawn on the scene; its number is text', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final app = await _app();
    await startRolling(app, _day1);
    await liveDays(app, _d(1), _d(3));
    at(app, _d(4));
    await _launch(tester, app, AppRoutes.journey);
    final colors = WinterColors.night;
    final image = await _capture(tester);
    var measured = 0;
    final report = <String>[];
    for (final element in find.byType(JourneyMarker).evaluate()) {
      final marker = element.widget as JourneyMarker;
      if (!marker.day.state.isNeutral) continue;
      final box = element.renderObject! as RenderBox;
      if (!box.attached || !box.hasSize) continue;
      final rect = box.localToGlobal(Offset.zero) & box.size;
      if (rect.top < 0 || rect.bottom > 800) continue;
      final size = marker.day.state.size;
      final c = rect.center;
      // The disc, inside the edge but off the number; the edge on the
      // circle (a solid edge, or a dash at 0°).
      final disc = image.colorAt(c + Offset(0, -size * 0.36));
      final edge = image.colorAt(c + Offset(size / 2 - 0.7, 0));
      final outside = image.colorAt(c + Offset(size / 2 + 4, 0));
      final edgeOnDisc = contrastRatio(edge, disc);
      report.add(
        'Day ${marker.day.dayNumber}: edge ${edge.toARGB32().toRadixString(16)} '
        'disc ${disc.toARGB32().toRadixString(16)} '
        'scene ${outside.toARGB32().toRadixString(16)}: '
        '${edgeOnDisc.toStringAsFixed(2)}:1 on the disc, '
        '${contrastRatio(edge, outside).toStringAsFixed(2)}:1 on the scene',
      );
      expect(edgeOnDisc, greaterThanOrEqualTo(3), reason: report.last);
      measured++;
    }
    // ignore: avoid_print
    print('R5 marker contrast:\n${report.join('\n')}');
    expect(measured, greaterThan(0), reason: 'neutral markers were measured');
    // The number stays text-coloured, 4.5:1 or more on the disc.
    expect(
      contrastRatio(colors.textSecondary, colors.skyTop),
      greaterThanOrEqualTo(4.5),
    );
    await _close(tester);
  });
}
