import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/release/android_component_audit.dart';

/// Phase 13E2: the APK component audit (CI and the release script) against
/// real aapt2 dumps of a Phase 13E2 release build
/// (test/fixtures/apk_audit), and against mutations of them: each rule
/// must catch the change it exists for.
void main() {
  final manifest = File('test/fixtures/apk_audit/manifest.txt')
      .readAsStringSync();
  final info = File('test/fixtures/apk_audit/widget_info.txt')
      .readAsStringSync();
  final resources = File('test/fixtures/apk_audit/resources_excerpt.txt')
      .readAsStringSync();

  List<String> auditOf(String dump) => auditManifest(parseXmlTree(dump));

  /// [manifest] with the widget receiver's block edited by [edit].
  String editWidget(String Function(String block) edit) {
    final lines = manifest.split('\n');
    final start = lines.indexWhere(
      (l) =>
          l.contains('E: receiver') &&
          lines[lines.indexOf(l) + 2].contains(widgetProvider),
    );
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

  test('the 13E2 release build passes', () {
    expect(auditOf(manifest), isEmpty);
    expect(components(parseXmlTree(manifest)), hasLength(expectedComponents));
    expect(auditWidgetInfo(parseXmlTree(info)), isEmpty);
  });

  test('the widget info is found through the resource table', () {
    final id = widgetInfoResource(parseXmlTree(manifest));
    expect(id, '@0x7f100000');
    expect(resourcePath(resources, id!), 'res/qu.xml');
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

    test('a second widget provider (an interactive receiver)', () {
      final second = editWidget(
        (b) =>
            '$b\n${b.replaceAll('ArcProgressWidgetProvider', 'QuickHydrationWidgetProvider')}',
      );
      final findings = auditOf(second);
      expect(
        findings,
        contains(startsWith('Expected 20 components, found 21')),
      );
      expect(
        findings,
        contains(startsWith('Expected exactly one widget provider')),
      );
      expect(findings, contains(startsWith('APPWIDGET_UPDATE is received by')));
    });

    test('a removed widget provider', () {
      final removed = editWidget((_) => '');
      final findings = auditOf(removed);
      expect(
        findings,
        contains(startsWith('Expected 20 components, found 19')),
      );
      expect(findings, contains('$widgetProvider is declared 0 times'));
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
