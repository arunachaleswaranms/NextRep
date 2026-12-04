import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/theme/winter_theme.dart';
import 'package:nextrep/app/theme/winter_tokens.dart';
import 'package:nextrep/shared/widgets/choice_card.dart';
import 'package:nextrep/shared/widgets/empty_state_view.dart';
import 'package:nextrep/shared/widgets/inline_notice.dart';
import 'package:nextrep/shared/widgets/loading_view.dart';
import 'package:nextrep/shared/widgets/primary_button.dart';
import 'package:nextrep/shared/widgets/section_header.dart';
import 'package:nextrep/shared/widgets/settings_rows.dart';
import 'package:nextrep/shared/widgets/status_chip.dart';
import 'package:nextrep/shared/widgets/winter_action_button.dart';
import 'package:nextrep/shared/widgets/winter_dialogs.dart';
import 'package:nextrep/shared/widgets/winter_page_scaffold.dart';
import 'package:nextrep/shared/widgets/winter_progress_bar.dart';
import 'package:nextrep/shared/widgets/winter_snack.dart';

import '../support/a11y.dart';
import '../support/layouts.dart';

/// Phase 13B (spec § 4.4, DS4): every shared component exists and passes
/// the tap-target, labelled-target and contrast guidelines across the
/// layout matrix (2× / 360 dp, landscape, reduced motion), in high
/// contrast, with long localized-style strings; plus each component's
/// semantics, states and keyboard behaviour. All text is synthetic.

// Long strings in the shape of a long translation, to prove wrapping.
const _longTitle =
    'Tägliche Erinnerungen für Gewohnheiten und Wasserziele aktivieren';
const _longDescription =
    'Benachrichtigungen erscheinen nur zu den gewählten Zeiten und '
    'verändern niemals deine Punkte, Serien oder Fortschritte.';
const _longLabel = 'Sicherung jetzt erstellen und an einem Ort speichern';

// Built once: a rebuilt theme would make MaterialApp animate between
// themes on every pump.
final _themes = {
  WinterColors.night: buildWinterTheme(),
  WinterColors.highContrast: buildWinterTheme(WinterColors.highContrast),
};

Widget _host(Widget child, {WinterColors? palette}) {
  final theme = _themes[palette ?? WinterColors.night]!;
  return MaterialApp(
    theme: theme,
    home: Scaffold(
      backgroundColor: theme.extension<WinterColors>()!.background,
      body: SafeArea(child: child),
    ),
  );
}

/// Every component, enabled and disabled, with long strings.
Widget _gallery() => ListView(
  padding: const EdgeInsets.all(WinterSpacing.md),
  children: [
    const SectionHeader(title: 'HABITS', kicker: 'WINTER ARC'),
    SectionHeader(
      title: _longTitle.toUpperCase(),
      trailing: IconButton(
        tooltip: 'Edit',
        onPressed: () {},
        icon: const Icon(Icons.edit),
      ),
    ),
    SettingsSwitchRow(
      title: _longTitle,
      description: _longDescription,
      status: 'On · 21:00',
      value: true,
      onChanged: (_) {},
    ),
    const SettingsSwitchRow(
      title: 'Unavailable switch',
      value: false,
      onChanged: null,
    ),
    SettingsNavRow(title: 'Reminders', status: 'Off', onTap: () {}),
    const SettingsNavRow(title: 'Disabled row', onTap: null),
    const SettingsRow(title: 'Version', status: '1.3.0'),
    Wrap(
      spacing: WinterSpacing.sm,
      runSpacing: WinterSpacing.sm,
      children: [
        const StatusChip(label: 'ACTIVE', color: Color(0xFF3DE0FF)),
        const StatusChip(
          label: 'MINIMUM DAY',
          color: Color(0xFFFF9F5A),
          icon: Icons.shield_moon_outlined,
        ),
        StatusChip(
          label: _longLabel.toUpperCase(),
          color: const Color(0xFFFFD166),
          emphasis: StatusChipEmphasis.quiet,
        ),
      ],
    ),
    const SizedBox(height: WinterSpacing.md),
    const WinterProgressBar(value: 0.4, semanticsLabel: 'Water progress'),
    const SizedBox(height: WinterSpacing.md),
    WinterActionButton.primary(label: _longLabel, onPressed: () {}),
    const SizedBox(height: WinterSpacing.sm),
    WinterActionButton.secondary(
      label: 'Save for Later',
      icon: Icons.bookmark_border,
      expand: true,
      onPressed: () {},
    ),
    WinterActionButton.tertiary(label: 'Not now', onPressed: () {}),
    WinterActionButton.destructive(label: 'Replace Data', onPressed: () {}),
    const SizedBox(height: WinterSpacing.sm),
    const WinterActionButton.primary(label: 'Unavailable', onPressed: null),
    const SizedBox(height: WinterSpacing.sm),
    const WinterActionButton.primary(
      label: 'Saving',
      onPressed: null,
      busy: true,
    ),
    const SizedBox(height: WinterSpacing.sm),
    ChoiceCard(
      title: 'Rolling Arc',
      description: _longDescription,
      selected: true,
      onTap: () {},
    ),
    ChoiceCard(title: 'Seasonal Arc', selected: false, onTap: () {}),
    InlineNotice(
      icon: Icons.info_outline,
      title: 'Notifications are off',
      message: _longDescription,
      action: WinterActionButton.tertiary(label: 'Turn on', onPressed: () {}),
    ),
    const Center(child: LoadingView.inline()),
    const EmptyStateView.inline(
      icon: Icons.edit_note_rounded,
      title: 'No reflections yet',
      message: _longDescription,
    ),
  ],
);

void main() {
  group('gallery across the layout matrix (DS4, X1–X4)', () {
    for (final layout in layoutMatrix) {
      testWidgets('${layout.name}: no overflow; guidelines pass', (
        tester,
      ) async {
        applyLayout(tester, layout);
        await tester.pumpWidget(_host(_gallery()));
        // The gallery holds indeterminate spinners, which never settle
        // (with or without reduced motion), so frames are pumped by time.
        await tester.pump(const Duration(seconds: 1));
        expectNoLayoutErrors(tester, layout.name);
        // Scroll through so every component is laid out and checked.
        final scrollable = find.byType(Scrollable).first;
        for (var i = 0; i < 12; i++) {
          await expectA11yGuidelines(tester);
          await tester.drag(scrollable, const Offset(0, -300));
          await tester.pump(const Duration(seconds: 1));
          expectNoLayoutErrors(tester, '${layout.name}, scrolled');
        }
      });
    }

    testWidgets('high contrast: guidelines pass', (tester) async {
      applyLayout(tester, phone2x);
      await tester.pumpWidget(
        _host(_gallery(), palette: WinterColors.highContrast),
      );
      await tester.pump(const Duration(seconds: 1));
      final scrollable = find.byType(Scrollable).first;
      for (var i = 0; i < 12; i++) {
        await expectA11yGuidelines(tester);
        await tester.drag(scrollable, const Offset(0, -300));
        await tester.pump(const Duration(seconds: 1));
      }
      expectNoLayoutErrors(tester, 'high contrast');
    });

    testWidgets('reduced motion: with no spinner on screen, nothing animates '
        'once settled', (tester) async {
      applyLayout(tester, phone13xReducedMotion);
      await tester.pumpWidget(
        _host(
          ListView(
            children: [
              const SectionHeader(title: 'HABITS', kicker: 'WINTER ARC'),
              const WinterProgressBar(value: 0.6, semanticsLabel: 'Progress'),
              ChoiceCard(title: 'Rolling Arc', selected: true, onTap: () {}),
              const StatusChip(label: 'ACTIVE', color: Color(0xFF3DE0FF)),
              WinterActionButton.primary(label: 'Start', onPressed: () {}),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });

  group('SectionHeader', () {
    testWidgets('kicker and title are one heading; the action stays its own '
        'control', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(
          SectionHeader(
            title: 'HABITS',
            kicker: 'WINTER ARC',
            trailing: IconButton(
              tooltip: 'About habits',
              onPressed: () {},
              icon: const Icon(Icons.info_outline),
            ),
          ),
        ),
      );
      final heading = tester.getSemantics(find.text('HABITS'));
      expect(heading.label, 'WINTER ARC\nHABITS');
      expect(heading.flagsCollection.isHeader, isTrue);
      final action = tester.getSemantics(find.byType(IconButton));
      expect(action.flagsCollection.isHeader, isFalse);
      expect(action.tooltip, 'About habits');
      expect(tester.getSize(find.byType(IconButton)).height, 48);
      handle.dispose();
    });
  });

  group('settings rows', () {
    testWidgets('a switch row is one node: switch, title, state; the row '
        'toggles once per tap', (tester) async {
      final handle = tester.ensureSemantics();
      final changes = <bool>[];
      await tester.pumpWidget(
        _host(
          SettingsSwitchRow(
            title: 'Daily reminder',
            description: 'One nudge in the evening.',
            status: 'On · 21:00',
            value: true,
            onChanged: changes.add,
          ),
        ),
      );
      // The row and its switch are one merged node.
      final node = tester
          .getSemantics(find.byType(SettingsSwitchRow))
          .getSemanticsData();
      expect(node.label, contains('Daily reminder'));
      expect(node.label, contains('One nudge in the evening.'));
      expect(node.label, contains('On · 21:00'));
      expect(node.flagsCollection.isToggled, Tristate.isTrue);
      expect(node.flagsCollection.isEnabled, Tristate.isTrue);
      // No second switch node under the row.
      expect(
        find.descendant(
          of: find.byType(SettingsSwitchRow),
          matching: find.bySemanticsLabel(RegExp('Daily reminder')),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Daily reminder'));
      await tester.pump();
      expect(changes, [false]);
      expect(
        tester.getSize(find.byType(SettingsSwitchRow)).height,
        greaterThanOrEqualTo(48),
      );
      handle.dispose();
    });

    testWidgets('a disabled switch row is announced as disabled and ignores '
        'taps', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(
          const SettingsSwitchRow(
            title: 'Hydration Coach',
            value: false,
            onChanged: null,
          ),
        ),
      );
      final node = tester
          .getSemantics(find.byType(SettingsSwitchRow))
          .getSemanticsData();
      expect(node.flagsCollection.isEnabled, Tristate.isFalse);
      await tester.tap(find.text('Hydration Coach'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      handle.dispose();
    });

    testWidgets('a navigation row is a button with its status; it opens once', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var opened = 0;
      await tester.pumpWidget(
        _host(
          SettingsNavRow(
            title: 'Reminders',
            status: 'Off',
            onTap: () => opened++,
          ),
        ),
      );
      final node = tester.getSemantics(find.byType(SettingsNavRow));
      expect(node.label, 'Reminders\nOff');
      expect(node.flagsCollection.isButton, isTrue);
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
      await tester.tap(find.text('Reminders'));
      expect(opened, 1);
      expect(
        tester.getSize(find.byType(SettingsNavRow)).height,
        greaterThanOrEqualTo(48),
      );
      handle.dispose();
    });

    testWidgets('an informational row has no tap action', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(const SettingsRow(title: 'Version', status: '1.3.0')),
      );
      final node = tester.getSemantics(find.byType(SettingsRow));
      expect(node.label, 'Version\n1.3.0');
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
      handle.dispose();
    });
  });

  group('StatusChip', () {
    testWidgets('states its status in words, with an optional spoken form', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(
          const Column(
            children: [
              StatusChip(
                label: 'ACTIVE',
                color: Color(0xFF3DE0FF),
                icon: Icons.play_arrow_rounded,
              ),
              StatusChip(
                label: '120 XP',
                color: Color(0xFFFFB45C),
                semanticLabel: '120 XP in total',
              ),
            ],
          ),
        ),
      );
      expect(find.text('ACTIVE'), findsOneWidget);
      expect(find.bySemanticsLabel('120 XP in total'), findsOneWidget);
      expect(find.bySemanticsLabel('120 XP'), findsNothing);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  });

  group('WinterProgressBar', () {
    testWidgets('has its label and a percentage value', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(
          const WinterProgressBar(
            value: 0.4,
            semanticsLabel: 'Water progress',
            motion: WinterProgressMotion.none,
          ),
        ),
      );
      final node = tester.getSemantics(find.byType(LinearProgressIndicator));
      expect(node.label, 'Water progress');
      expect(node.value, '40'); // Flutter's default: the percentage number
      handle.dispose();
    });

    test('keeps the value within 0..1', () {
      double clamp(double v) =>
          WinterProgressBar(value: v, semanticsLabel: 'x').clampedValue;
      expect(clamp(-1), 0);
      expect(clamp(0.25), 0.25);
      expect(clamp(3), 1);
      expect(clamp(double.nan), 0);
      expect(clamp(double.infinity), 1);
    });

    testWidgets('tweens to a new value with motion on', (tester) async {
      Widget bar(double v) =>
          _host(WinterProgressBar(value: v, semanticsLabel: 'Water progress'));
      await tester.pumpWidget(bar(0));
      await tester.pumpWidget(bar(1));
      await tester.pump(const Duration(milliseconds: 50));
      final mid = tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value!;
      expect(mid, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        1,
      );
    });

    testWidgets('under reduced motion it jumps to the value and schedules no '
        'frame', (tester) async {
      applyLayout(tester, phone13xReducedMotion);
      Widget bar(double v) =>
          _host(WinterProgressBar(value: v, semanticsLabel: 'Water progress'));
      await tester.pumpWidget(bar(0));
      await tester.pumpAndSettle();
      await tester.pumpWidget(bar(0.75));
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        0.75,
      );
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });

  group('WinterActionButton', () {
    testWidgets('heights: primary 56, secondary and tertiary 48, destructive '
        '56; dialog actions 48 and only as wide as their label', (
      tester,
    ) async {
      applyLayout(tester, phone1x);
      await tester.pumpWidget(
        _host(
          Column(
            children: [
              WinterActionButton.primary(label: 'Start', onPressed: () {}),
              WinterActionButton.secondary(label: 'Save', onPressed: () {}),
              WinterActionButton.tertiary(label: 'Cancel', onPressed: () {}),
              WinterActionButton.destructive(label: 'Delete', onPressed: () {}),
              WinterActionButton.primary(
                label: 'OK',
                dialog: true,
                onPressed: () {},
              ),
              WinterActionButton.destructive(
                label: 'Replace',
                dialog: true,
                onPressed: () {},
              ),
            ],
          ),
        ),
      );
      Finder button(String label) => find
          .ancestor(
            of: find.text(label),
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
          )
          .first;
      double height(String label) => tester.getSize(button(label)).height;
      double width(String label) => tester.getSize(button(label)).width;
      expect(height('Start'), 56);
      expect(width('Start'), 360);
      expect(height('Save'), 48);
      expect(height('Cancel'), 48);
      expect(height('Delete'), 56);
      expect(height('OK'), 48);
      expect(width('OK'), lessThan(200));
      expect(height('Replace'), 48);
      expect(width('Replace'), lessThan(200));
    });

    testWidgets('destructive: dark text on danger, readable', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(
          WinterActionButton.destructive(
            label: 'Replace Data',
            onPressed: () {},
          ),
        ),
      );
      final colors = WinterColors.night;
      final material = tester.widget<Material>(
        find.descendant(
          of: find.byType(FilledButton),
          matching: find.byType(Material),
        ),
      );
      expect(material.color, colors.danger);
      expect(material.textStyle?.color, colors.background);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgets('busy: disabled, keeps its name, never runs the callback', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var runs = 0;
      await tester.pumpWidget(
        _host(
          WinterActionButton.primary(
            label: 'Start Challenge',
            busy: true,
            onPressed: () => runs++,
          ),
        ),
      );
      await tester.tap(find.byType(FilledButton), warnIfMissed: false);
      expect(runs, 0);
      final node = tester.getSemantics(find.byType(FilledButton));
      expect(node.label, 'Start Challenge');
      expect(node.flagsCollection.isEnabled, Tristate.isFalse);
      final spinner = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(spinner.semanticsLabel, isNotNull);
      expect(tester.getSize(find.byType(CircularProgressIndicator)).width, 20);
      handle.dispose();
    });

    testWidgets('PrimaryButton is the primary action, busy semantics kept', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(
          const PrimaryButton(label: 'Confirm', onPressed: null, busy: true),
        ),
      );
      expect(find.byType(FilledButton), findsOneWidget);
      expect(tester.getSemantics(find.byType(FilledButton)).label, 'Confirm');
      expect(tester.getSize(find.byType(FilledButton)).height, 56);
      handle.dispose();
    });

    testWidgets('keyboard: focus, then Enter and Space each run it once', (
      tester,
    ) async {
      var runs = 0;
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        _host(
          WinterActionButton.secondary(
            label: 'Save',
            focusNode: focus,
            onPressed: () => runs++,
          ),
        ),
      );
      focus.requestFocus();
      await tester.pump();
      expect(focus.hasPrimaryFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(runs, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(runs, 2);
    });

    testWidgets('a tap runs it exactly once', (tester) async {
      var runs = 0;
      await tester.pumpWidget(
        _host(
          WinterActionButton.tertiary(label: 'Undo', onPressed: () => runs++),
        ),
      );
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(runs, 1);
    });
  });

  group('ChoiceCard', () {
    testWidgets('one node: a selected button in a group, with its text', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        _host(
          ListView(
            children: [
              ChoiceCard(
                title: 'Rolling Arc',
                description: 'Starts today.',
                selected: true,
                onTap: () => taps++,
              ),
              const ChoiceCard(
                title: 'Seasonal Arc',
                selected: false,
                onTap: null,
              ),
            ],
          ),
        ),
      );
      final node = tester.getSemantics(find.text('Rolling Arc'));
      expect(node.label, 'Rolling Arc\nStarts today.');
      expect(node.flagsCollection.isSelected, Tristate.isTrue);
      expect(node.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
      expect(node.flagsCollection.isButton, isTrue);
      final other = tester.getSemantics(find.text('Seasonal Arc'));
      expect(other.flagsCollection.isSelected, Tristate.isFalse);
      expect(other.flagsCollection.isEnabled, Tristate.isFalse);
      // Selection is drawn, not only coloured.
      expect(find.byIcon(Icons.radio_button_checked_rounded), findsOneWidget);
      expect(find.byIcon(Icons.radio_button_unchecked_rounded), findsOneWidget);
      await tester.tap(find.text('Rolling Arc'));
      expect(taps, 1);
      handle.dispose();
    });
  });

  group('InlineNotice', () {
    testWidgets('shows all of its text; the action is a separate control', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(
          InlineNotice(
            icon: Icons.notifications_off_outlined,
            title: 'Notifications are off',
            message: _longDescription,
            action: WinterActionButton.tertiary(
              label: 'Turn on',
              onPressed: () {},
            ),
          ),
        ),
      );
      expect(find.text(_longDescription), findsOneWidget);
      final notice = tester.getSemantics(find.text('Notifications are off'));
      expect(notice.label, 'Notifications are off\n$_longDescription');
      final action = tester.getSemantics(find.text('Turn on'));
      expect(action.flagsCollection.isButton, isTrue);
      expect(action.label, 'Turn on');
      handle.dispose();
    });
  });

  group('dialogs', () {
    Future<bool?> open(
      WidgetTester tester, {
      bool destructive = false,
      bool barrierDismissible = true,
    }) async {
      bool? result;
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () async {
                  result = destructive
                      ? await destructiveConfirmDialog(
                          context,
                          title: 'Replace current data?',
                          message: 'This device has 2 Arcs.',
                          confirmLabel: 'Replace Data',
                          keepLabel: 'Cancel',
                          barrierDismissible: barrierDismissible,
                        )
                      : await confirmDialog(
                          context,
                          title: 'Export Backup',
                          message: 'Store it somewhere you trust.',
                          confirmLabel: 'Choose Location',
                          barrierDismissible: barrierDismissible,
                        );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('confirm completes with true', (tester) async {
      bool? result;
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await confirmDialog(
                context,
                title: 'Export Backup',
                confirmLabel: 'Choose Location',
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose Location'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });

    for (final (how, dismiss)
        in <(String, Future<void> Function(WidgetTester))>[
          ('Cancel', (t) => t.tap(find.text('Cancel'))),
          ('a tap outside', (t) => t.tapAt(const Offset(4, 4))),
          ('the back button', (t) => t.binding.handlePopRoute()),
          ('Esc', (t) => t.sendKeyEvent(LogicalKeyboardKey.escape)),
        ]) {
      testWidgets('$how completes with false and changes nothing', (
        tester,
      ) async {
        bool? result = true;
        await tester.pumpWidget(
          _host(
            Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () async => result = await confirmDialog(
                    context,
                    title: 'Export Backup',
                    confirmLabel: 'Choose Location',
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        await dismiss(tester);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(result, isFalse);
      });
    }

    testWidgets('a dialog that may not be dismissed outside stays open', (
      tester,
    ) async {
      await open(tester, barrierDismissible: false);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('actions are 48 dp, never full width; destructive confirm is '
        'danger-filled; guidelines pass at 2×', (tester) async {
      applyLayout(tester, phone2x);
      final handle = tester.ensureSemantics();
      await open(tester, destructive: true);
      final confirm = find.widgetWithText(FilledButton, 'Replace Data');
      final keep = find.widgetWithText(TextButton, 'Cancel');
      expect(tester.getSize(confirm).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(keep).height, greaterThanOrEqualTo(48));
      final dialogWidth = tester.getSize(find.byType(AlertDialog)).width;
      expect(tester.getSize(confirm).width, lessThan(dialogWidth - 48));
      final material = tester.widget<Material>(
        find.descendant(of: confirm, matching: find.byType(Material)),
      );
      expect(material.color, WinterColors.night.danger);
      expectNoLayoutErrors(tester, 'dialog at 2×');
      await expectA11yGuidelines(tester);
      handle.dispose();
    });
  });

  group('LoadingView', () {
    testWidgets('every spinner is labelled; inline sizes are 20 and 32 dp', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(
          const Column(
            children: [
              SizedBox(height: 80, child: LoadingView()),
              LoadingView.inline(label: 'Saving'),
              LoadingView.inline(label: 'Checking', size: LoadingSize.button),
            ],
          ),
        ),
      );
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
      expect(find.bySemanticsLabel('Saving'), findsOneWidget);
      expect(find.bySemanticsLabel('Checking'), findsOneWidget);
      final sizes = tester
          .widgetList<CircularProgressIndicator>(
            find.byType(CircularProgressIndicator),
          )
          .map((s) => tester.getSize(find.byWidget(s)).width)
          .toList();
      expect(sizes.skip(1), [32, 20]);
      handle.dispose();
    });
  });

  group('EmptyStateView', () {
    testWidgets('one description node; an action stays its own button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(
          EmptyStateView(
            icon: Icons.edit_note_rounded,
            title: 'No reflections yet',
            message: 'Write one tonight.',
            action: WinterActionButton.secondary(
              label: 'Write',
              onPressed: () {},
            ),
          ),
        ),
      );
      final text = tester.getSemantics(find.text('No reflections yet'));
      expect(text.label, 'No reflections yet\nWrite one tonight.');
      expect(
        tester.getSemantics(find.text('Write')).flagsCollection.isButton,
        isTrue,
      );
      expect(
        tester.getSize(find.byIcon(Icons.edit_note_rounded)).width,
        WinterSizes.stateIcon,
      );
      handle.dispose();
    });
  });

  group('showWinterSnack', () {
    Future<BuildContext> host(WidgetTester tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (c) {
              context = c;
              return const SizedBox.expand();
            },
          ),
        ),
      );
      return context;
    }

    testWidgets('replaces the SnackBar showing; without an action it closes '
        'after Flutter\'s default 4 s', (tester) async {
      final context = await host(tester);
      showWinterSnack(context, 'First');
      await tester.pump();
      showWinterSnack(context, 'Second');
      await tester.pumpAndSettle();
      expect(find.text('First'), findsNothing);
      expect(find.text('Second'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 3900));
      expect(find.text('Second'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text('Second'), findsNothing);
    });

    testWidgets('passes a duration through unchanged', (tester) async {
      final context = await host(tester);
      showWinterSnack(context, 'Short', duration: const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 2100));
      await tester.pumpAndSettle();
      expect(find.text('Short'), findsNothing);
    });

    testWidgets('an action runs once; with an action and no persist it keeps '
        'Flutter\'s default (it stays until used)', (tester) async {
      final context = await host(tester);
      var undone = 0;
      showWinterSnack(
        context,
        'Water done',
        actionLabel: 'Undo',
        onAction: () => undone++,
        duration: const Duration(seconds: 4),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('Water done'), findsOneWidget);
      final bar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(bar.duration, const Duration(seconds: 4));
      expect(bar.persist, isTrue);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(undone, 1);
      expect(find.text('Water done'), findsNothing);
    });
  });

  group('WinterPageScaffold', () {
    testWidgets('one title; content within 600 dp; insets respected in '
        'landscape', (tester) async {
      applyLayout(tester, tabletLandscape);
      tester.view.padding = const FakeViewPadding(left: 90, right: 90);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildWinterTheme(),
          home: const WinterPageScaffold(
            title: 'Reminders',
            children: [Text('Body text')],
          ),
        ),
      );
      expect(find.text('Reminders'), findsOneWidget);
      final list = tester.getRect(find.byType(ListView));
      expect(list.width, lessThanOrEqualTo(WinterLayout.contentMaxWidth));
      final body = tester.getRect(find.text('Body text'));
      expect(body.left, greaterThanOrEqualTo(30 + WinterSpacing.lg));
      expectNoLayoutErrors(tester, 'scaffold');
    });

    testWidgets('pushed screens use the 24 dp gutter, tab screens 16 dp', (
      tester,
    ) async {
      applyLayout(tester, phone1x);
      for (final (dense, gutter) in [(false, 24.0), (true, 16.0)]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildWinterTheme(),
            home: WinterPageScaffold(
              title: 'Title',
              dense: dense,
              children: const [Text('Body text')],
            ),
          ),
        );
        expect(tester.getRect(find.text('Body text')).left, gutter);
      }
    });
  });
}
