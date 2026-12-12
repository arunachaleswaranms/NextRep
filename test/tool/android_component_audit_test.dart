import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/release/android_component_audit.dart';

/// Phases 13E2 and 13E3: the APK component audit (CI and the release script)
/// against real aapt2 dumps of a Phase 13E3 release build
/// (test/fixtures/apk_audit), and against mutations of them: each rule
/// must catch the change it exists for.
void main() {
  final manifest = File('test/fixtures/apk_audit/manifest.txt')
      .readAsStringSync();
  final info = File('test/fixtures/apk_audit/widget_info.txt')
      .readAsStringSync();
  final waterInfo = File('test/fixtures/apk_audit/water_widget_info.txt')
      .readAsStringSync();
  final resources = File('test/fixtures/apk_audit/resources_excerpt.txt')
      .readAsStringSync();

  List<String> auditOf(String dump) => auditManifest(parseXmlTree(dump));

  /// [manifest] with the block of receiver [name] edited by [edit].
  String editReceiver(String name, String Function(String block) edit) {
    final lines = manifest.split('\n');
    final start = [
      for (var i = 0; i < lines.length - 2; i++)
        if (lines[i].contains('E: receiver') &&
            lines.sublist(i + 1, i + 3).any((l) => l.contains('"$name"')))
          i,
    ].single;
    var end = start + 1;
    while (end < lines.length &&
        !RegExp(r'^          E: ').hasMatch(lines[end])) {
      end++;
    }
    final block = lines.sublist(start, end).join('\n');
    return [
      ...lines.sublist(0, start),
      edit(block),
      ...lines.sublist(end),
    ].join('\n');
  }

  String editWidget(String Function(String block) edit) =>
      editReceiver(widgetProvider, edit);
  String editWater(String Function(String block) edit) =>
      editReceiver(waterProvider, edit);
  String editAction(String Function(String block) edit) =>
      editReceiver(actionReceiver, edit);

  test('the 13E3 release build passes', () {
    expect(auditOf(manifest), isEmpty);
    expect(expectedComponents, 22);
    expect(components(parseXmlTree(manifest)), hasLength(expectedComponents));
    expect(auditWidgetInfo(parseXmlTree(info)), isEmpty);
    expect(auditWidgetInfo(parseXmlTree(waterInfo)), isEmpty);
  });

  test('each widget info is found through the resource table', () {
    final parsed = parseXmlTree(manifest);
    final id = widgetInfoResource(parsed);
    expect(id, '@0x7f100000');
    expect(resourcePath(resources, id!), 'res/qu.xml');
    final waterId = widgetInfoResource(parsed, waterProvider);
    expect(waterId, '@0x7f100003');
    expect(resourcePath(resources, waterId!), 'res/vI.xml');
    expect(widgetInfoResource(parsed, actionReceiver), isNull);
    expect(resourcePath(resources, '@0x7f999999'), isNull);
  });

  group('mutations fail', () {
    test('an exported widget provider', () {
      final mutated = editWidget(
        (b) => b.replaceFirst(
          'exported(0x01010010)=false',
          'exported(0x01010010)=true',
        ),
      );
      expect(auditOf(mutated), [
        'Exported component outside the allowlist: $widgetProvider',
        '$widgetProvider must be android:exported="false"',
      ]);
    });

    test('a widget provider in another process', () {
      final mutated = editWidget(
        (b) => b.replaceFirst(
          'exported(0x01010010)=false',
          'exported(0x01010010)=false\n'
              '            A: http://schemas.android.com/apk/res/android:process(0x01010011)=":widget" (Raw: ":widget")',
        ),
      );
      expect(auditOf(mutated).single, contains('main process'));
    });

    test('a missing or an extra broadcast', () {
      final missing = editWidget(
        (b) => b.replaceFirst(
          'android.intent.action.TIMEZONE_CHANGED',
          'android.intent.action.DATE_CHANGED',
        ),
      );
      expect(auditOf(missing).single, contains('receives'));
      final extra = editWidget(
        (b) => b.replaceFirst(
          '"android.intent.action.TIME_SET" (Raw: "android.intent.action.TIME_SET")',
          '"android.intent.action.TIME_SET" (Raw: "android.intent.action.TIME_SET")\n'
              '                  E: action (line=135)\n'
              '                    A: http://schemas.android.com/apk/res/android:name(0x01010003)="com.nextrep.nextrep.widget.LOG_WATER" (Raw: "com.nextrep.nextrep.widget.LOG_WATER")',
        ),
      );
      expect(auditOf(extra).single, contains('receives'));
    });

    test('a third widget provider', () {
      final third = editWidget(
        (b) =>
            '$b\n${b.replaceAll('ArcProgressWidgetProvider', 'StreakWidgetProvider')}',
      );
      final findings = auditOf(third);
      expect(
        findings,
        contains(startsWith('Expected 22 components, found 23')),
      );
      expect(
        findings,
        contains(startsWith('Expected exactly the widget providers')),
      );
      expect(findings, contains(startsWith('APPWIDGET_UPDATE is received by')));
    });

    test('a removed widget provider', () {
      final removed = editWidget((_) => '');
      final findings = auditOf(removed);
      expect(
        findings,
        contains(startsWith('Expected 22 components, found 21')),
      );
      expect(findings, contains('$widgetProvider is declared 0 times'));
    });

    test('a removed Quick Hydration provider or action receiver', () {
      final noWater = auditOf(editWater((_) => ''));
      expect(noWater, contains(startsWith('Expected 22 components, found 21')));
      expect(noWater, contains('$waterProvider is declared 0 times'));
      expect(
        noWater,
        contains(startsWith('Expected exactly the widget providers')),
      );
      final noAction = auditOf(editAction((_) => ''));
      expect(
        noAction,
        contains(startsWith('Expected 22 components, found 21')),
      );
      expect(noAction, contains('$actionReceiver is declared 0 times'));
    });

    test('an exported Quick Hydration provider', () {
      final mutated = editWater(
        (b) => b.replaceFirst(
          'exported(0x01010010)=false',
          'exported(0x01010010)=true',
        ),
      );
      expect(auditOf(mutated), [
        'Exported component outside the allowlist: $waterProvider',
        '$waterProvider must be android:exported="false"',
      ]);
    });

    test('an exported action receiver', () {
      final mutated = editAction(
        (b) => b.replaceFirst(
          'exported(0x01010010)=false',
          'exported(0x01010010)=true',
        ),
      );
      expect(auditOf(mutated), [
        'Exported component outside the allowlist: $actionReceiver',
        '$actionReceiver must be android:exported="false"',
      ]);
    });

    const logAction =
        '                  E: action (line=999)\n'
        '                    A: http://schemas.android.com/apk/res/android:name(0x01010003)="com.nextrep.nextrep.widget.action.LOG_GLASS" (Raw: "com.nextrep.nextrep.widget.action.LOG_GLASS")';

    test('the "+1" action in the Quick Hydration provider\'s filter', () {
      final mutated = editWater(
        (b) => b.replaceFirst(
          '"android.appwidget.action.APPWIDGET_UPDATE")',
          '"android.appwidget.action.APPWIDGET_UPDATE")\n$logAction',
        ),
      );
      expect(auditOf(mutated).single, contains('receives'));
    });

    test('Quick Hydration listening to time changes itself', () {
      final mutated = editWater(
        (b) => b.replaceFirst(
          '"android.appwidget.action.APPWIDGET_UPDATE")',
          '"android.appwidget.action.APPWIDGET_UPDATE")\n'
              '                  E: action (line=998)\n'
              '                    A: http://schemas.android.com/apk/res/android:name(0x01010003)="android.intent.action.TIME_SET" (Raw: "android.intent.action.TIME_SET")',
        ),
      );
      expect(auditOf(mutated).single, contains('receives'));
    });

    test('an intent filter on the action receiver', () {
      final mutated = editAction(
        (b) =>
            '$b\n'
            '              E: intent-filter (line=997)\n'
            '$logAction',
      );
      expect(auditOf(mutated), ['$actionReceiver must have no intent filter']);
    });

    test('the action receiver as a widget provider, or in another process', () {
      final asProvider = editAction(
        (b) =>
            '$b\n'
            '              E: meta-data (line=996)\n'
            '                A: http://schemas.android.com/apk/res/android:name(0x01010003)="android.appwidget.provider" (Raw: "android.appwidget.provider")\n'
            '                A: http://schemas.android.com/apk/res/android:resource(0x01010025)=@0x7f100003',
      );
      final findings = auditOf(asProvider);
      expect(
        findings,
        contains(startsWith('Expected exactly the widget providers')),
      );
      expect(findings, contains('$actionReceiver declares meta-data'));
      final elsewhere = editAction(
        (b) => b.replaceFirst(
          'exported(0x01010010)=false',
          'exported(0x01010010)=false\n'
              '            A: http://schemas.android.com/apk/res/android:process(0x01010011)=":widget" (Raw: ":widget")',
        ),
      );
      expect(auditOf(elsewhere).single, contains('main process'));
    });

    test('a permission on the action receiver', () {
      final mutated = editAction(
        (b) => b.replaceFirst(
          'exported(0x01010010)=false',
          'exported(0x01010010)=false\n'
              '            A: http://schemas.android.com/apk/res/android:permission(0x01010006)="com.nextrep.nextrep.LOG" (Raw: "com.nextrep.nextrep.LOG")',
        ),
      );
      expect(auditOf(mutated).single, contains('declares a permission'));
    });

    test('an added or a removed permission', () {
      final added = manifest.replaceFirst(
        '"android.permission.INTERNET" (Raw: "android.permission.INTERNET")',
        '"android.permission.INTERNET" (Raw: "android.permission.INTERNET")\n'
            '      E: uses-permission (line=995)\n'
            '        A: http://schemas.android.com/apk/res/android:name(0x01010003)="android.permission.SCHEDULE_EXACT_ALARM" (Raw: "android.permission.SCHEDULE_EXACT_ALARM")',
      );
      expect(auditOf(added), [
        'Unexpected permission: android.permission.SCHEDULE_EXACT_ALARM',
      ]);
      final removed = manifest.replaceFirst(
        '"android.permission.VIBRATE" (Raw: "android.permission.VIBRATE")',
        '"android.permission.VIBRATION" (Raw: "android.permission.VIBRATION")',
      );
      expect(
        auditOf(removed),
        containsAll([
          'Unexpected permission: android.permission.VIBRATION',
          'Expected permission missing: android.permission.VIBRATE',
        ]),
      );
    });

    test('a newly exported library component', () {
      final exported = manifest.replaceFirstMapped(
        RegExp(
          r'(ForceStopRunnable\$BroadcastReceiver" \(Raw: "[^"]+"\)\n(?:\s+A: [^\n]+\n)*?\s+A: http://schemas.android.com/apk/res/android:exported\(0x01010010\)=)false',
        ),
        (m) => '${m[1]}true',
      );
      expect(exported, isNot(manifest));
      expect(auditOf(exported).single, contains('outside the allowlist'));
    });

    test('an allowlisted component no longer exported', () {
      final mutated = manifest.replaceFirstMapped(
        RegExp(
          r'(com\.nextrep\.nextrep\.MainActivity" \(Raw: "[^"]+"\)\n(?:\s+A: [^\n]+\n)*?\s+A: http://schemas.android.com/apk/res/android:exported\(0x01010010\)=)true',
        ),
        (m) => '${m[1]}false',
      );
      expect(mutated, isNot(manifest));
      expect(
        auditOf(mutated),
        contains(
          'Allowlisted component no longer exported: '
          'com.nextrep.nextrep.MainActivity',
        ),
      );
    });

    test('Quick Hydration\'s info: lock screen, polling, or a configuration', () {
      String withAttr(String from, String to) =>
          waterInfo.replaceFirst(from, to);
      expect(
        auditWidgetInfo(
          parseXmlTree(
            withAttr(
              'widgetCategory(0x010103c4)=0x00000001',
              'widgetCategory(0x010103c4)=0x00000002',
            ),
          ),
        ).single,
        contains('home_screen'),
      );
      expect(
        auditWidgetInfo(
          parseXmlTree(
            withAttr(
              'updatePeriodMillis(0x01010250)=0',
              'updatePeriodMillis(0x01010250)=1800000',
            ),
          ),
        ).single,
        contains('updatePeriodMillis'),
      );
      expect(
        auditWidgetInfo(
          parseXmlTree(
            '$waterInfo\n    A: http://schemas.android.com/apk/res/android:configure(0x0101024a)="com.nextrep.nextrep.Configure" (Raw: "com.nextrep.nextrep.Configure")',
          ),
        ).single,
        contains('configuration'),
      );
    });

    test('widget info: another category, polling, or a configuration', () {
      String withAttr(String from, String to) => info.replaceFirst(from, to);
      expect(
        auditWidgetInfo(
          parseXmlTree(
            withAttr(
              'widgetCategory(0x010103c4)=0x00000001',
              'widgetCategory(0x010103c4)=0x00000003',
            ),
          ),
        ).single,
        contains('home_screen'),
      );
      expect(
        auditWidgetInfo(
          parseXmlTree(
            withAttr(
              'updatePeriodMillis(0x01010250)=0',
              'updatePeriodMillis(0x01010250)=1800000',
            ),
          ),
        ).single,
        contains('updatePeriodMillis'),
      );
      expect(
        auditWidgetInfo(
          parseXmlTree(
            '$info\n    A: http://schemas.android.com/apk/res/android:configure(0x0101024a)="com.nextrep.nextrep.Configure" (Raw: "com.nextrep.nextrep.Configure")',
          ),
        ).single,
        contains('configuration'),
      );
    });
  });
}
