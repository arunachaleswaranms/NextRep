import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/release/android_component_audit.dart';

/// Phases 13E2, 13E3 and 13I-B: the APK component audit (CI and the release
/// script) against real aapt2 dumps of a Phase 13I-B release build
/// (test/fixtures/apk_audit), and against mutations of them: each rule
/// must catch the change it exists for. The dump of a 13E3 release build,
/// with the interactive widget's receiver, is the positive control.
void main() {
  final manifest = File('test/fixtures/apk_audit/manifest.txt')
      .readAsStringSync();
  final interactive = File(
    'test/fixtures/apk_audit/manifest_13e3_interactive.txt',
  ).readAsStringSync();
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

  /// A receiver block as aapt2 prints it, private and without a filter.
  String receiverBlock(String name) =>
      '          E: receiver (line=990)\n'
      '            A: http://schemas.android.com/apk/res/android:name(0x01010003)="$name" (Raw: "$name")\n'
      '            A: http://schemas.android.com/apk/res/android:exported(0x01010010)=false';

  test('the read-only release build passes: 21 components, 4 exported, '
      '7 permissions', () {
    expect(auditOf(manifest), isEmpty);
    expect(expectedComponents, 21);
    expect(expectedComponentNames, hasLength(expectedComponents));
    expect(exportedAllowlist, hasLength(4));
    expect(expectedPermissions, hasLength(7));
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
    expect(widgetInfoResource(parsed, mainActivity), isNull);
    expect(resourcePath(resources, '@0x7f999999'), isNull);
  });

  test('the interactive release build fails: its receiver is back', () {
    expect(auditOf(interactive), [
      startsWith('Expected 21 components, found 22'),
      'Unexpected component: com.nextrep.nextrep.widget.WidgetActionReceiver',
      'The interactive widget receiver is back: '
          'com.nextrep.nextrep.widget.WidgetActionReceiver',
    ]);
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
        contains(startsWith('Expected 21 components, found 22')),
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
        contains(startsWith('Expected 21 components, found 20')),
      );
      expect(findings, contains('$widgetProvider is declared 0 times'));
    });

    test('a removed NextRep Water provider', () {
      final noWater = auditOf(editWater((_) => ''));
      expect(noWater, contains(startsWith('Expected 21 components, found 20')));
      expect(noWater, contains('Expected component missing: $waterProvider'));
      expect(noWater, contains('$waterProvider is declared 0 times'));
      expect(
        noWater,
        contains(startsWith('Expected exactly the widget providers')),
      );
    });

    test('the interactive receiver, in its package or another', () {
      for (final name in [
        'com.nextrep.nextrep.widget.WidgetActionReceiver',
        'com.nextrep.nextrep.WidgetActionReceiver',
      ]) {
        final findings = auditOf(
          editWater((b) => '$b\n${receiverBlock(name)}'),
        );
        expect(
          findings,
          contains(startsWith('Expected 21 components, found 22')),
        );
        expect(
          findings,
          contains('The interactive widget receiver is back: $name'),
        );
      }
    });

    test('one component swapped for another: the count alone would pass', () {
      const other = 'com.nextrep.nextrep.widget.LogReceiver';
      const dropped = 'androidx.room.MultiInstanceInvalidationService';
      final mutated = manifest.replaceAll(dropped, other);
      expect(components(parseXmlTree(mutated)), hasLength(21));
      expect(
        auditOf(mutated),
        containsAll([
          'Unexpected component: $other',
          'Expected component missing: $dropped',
        ]),
      );
    });

    test('a component declared twice', () {
      final findings = auditOf(editWater((b) => '$b\n$b'));
      expect(
        findings,
        contains(startsWith('Expected 21 components, found 22')),
      );
      expect(findings, contains('$waterProvider is declared 2 times'));
    });

    test('a filter for "Open Water", or a link, on the launcher activity', () {
      const main =
          '"android.intent.action.MAIN" (Raw: "android.intent.action.MAIN")';
      const android = 'http://schemas.android.com/apk/res/android';
      for (final added in [
        '                  E: action (line=994)\n'
            '                    A: $android:name(0x01010003)="com.nextrep.nextrep.action.OPEN_WATER" (Raw: "com.nextrep.nextrep.action.OPEN_WATER")',
        '                  E: data (line=993)\n'
            '                    A: $android:scheme(0x01010027)="nextrep" (Raw: "nextrep")',
      ]) {
        // The activity's own filter, not the first MAIN (in <queries>).
        final mutated = manifest.replaceFirst(
          main,
          '$main\n$added',
          manifest.indexOf('"$mainActivity"'),
        );
        expect(mutated, isNot(manifest));
        expect(
          auditOf(mutated).single,
          startsWith('$mainActivity filters on more than MAIN'),
        );
      }
    });

    test('an exported NextRep Water provider', () {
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

    const logAction =
        '                  E: action (line=999)\n'
        '                    A: http://schemas.android.com/apk/res/android:name(0x01010003)="com.nextrep.nextrep.widget.action.LOG_GLASS" (Raw: "com.nextrep.nextrep.widget.action.LOG_GLASS")';

    test('the old "+1" action in the NextRep Water provider\'s filter', () {
      final mutated = editWater(
        (b) => b.replaceFirst(
          '"android.appwidget.action.APPWIDGET_UPDATE")',
          '"android.appwidget.action.APPWIDGET_UPDATE")\n$logAction',
        ),
      );
      expect(auditOf(mutated).single, contains('receives'));
    });

    test('NextRep Water listening to time changes itself', () {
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

    test('NextRep Water\'s info: lock screen, polling, or a configuration', () {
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
