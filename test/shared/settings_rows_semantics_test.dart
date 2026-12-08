import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/theme/winter_theme.dart';
import 'package:nextrep/shared/widgets/settings_rows.dart';

/// Phase 13D: a settings row is one merged node that states its own
/// enabled state, so a dimmed (disabled) row is announced as disabled and
/// exempt from the text-contrast check, as Flutter's tile alone was; an
/// enabled row is still checked.
void main() {
  Widget host(Widget child) => MaterialApp(
    theme: buildWinterTheme(),
    home: Scaffold(
      body: RadioGroup<int>(
        groupValue: 1,
        onChanged: (_) {},
        child: Column(children: [child]),
      ),
    ),
  );

  final disabled = <String, Widget>{
    'row': const SettingsRow(title: 'Data & Backup', enabled: false),
    'navigation row': const SettingsNavRow(title: 'Reminders', onTap: null),
    'switch row': const SettingsSwitchRow(
      title: 'Hydration Coach',
      value: false,
      onChanged: null,
    ),
    'radio row': const SettingsRadioRow<int>(
      value: 2,
      title: 'Ice Crystal',
      enabled: false,
    ),
  };

  for (final MapEntry(key: name, value: row) in disabled.entries) {
    testWidgets('a disabled $name is one node, marked disabled, exempt '
        'from text contrast', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(host(row));
      final node = tester.getSemantics(find.byWidget(row));
      expect(node.flagsCollection.isEnabled, Tristate.isFalse);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  }

  testWidgets('an enabled radio row is marked enabled and passes the '
      'guidelines', (tester) async {
    final handle = tester.ensureSemantics();
    const row = SettingsRadioRow<int>(value: 1, title: 'Ice Crystal');
    await tester.pumpWidget(host(row));
    final node = tester.getSemantics(find.bySemanticsLabel('Ice Crystal'));
    expect(node.flagsCollection.isEnabled, Tristate.isTrue);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });
}
