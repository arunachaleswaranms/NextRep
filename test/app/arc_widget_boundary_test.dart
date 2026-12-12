import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Phase 13E2: static checks of the read-only Arc Progress widget's
/// boundaries (ANDROID_WIDGET_SPEC § 5, § 6.6, § 8). The runtime behaviour
/// is covered by the JVM tests (android/app/src/test/.../widget) and the
/// Dart tests in test/features/arc_widget; these keep the source from
/// growing what 13E2 must not have.
Map<String, String> _sources(String root, String extension) => {
  for (final file in Directory(root).listSync(recursive: true))
    if (file is File && file.path.endsWith(extension))
      file.path.replaceAll(r'\', '/'): file.readAsStringSync(),
};

Set<String> _filesMatching(Map<String, String> sources, Pattern pattern) => {
  for (final MapEntry(:key, :value) in sources.entries)
    if (value.contains(pattern)) key,
};

/// [source] without comments, so a rule is about code, never about prose.
String _code(String source) => source
    .replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '')
    .replaceAll(RegExp(r'//[^\n]*'), '');

const _widgetDir = 'android/app/src/main/kotlin/com/nextrep/nextrep/widget';

void main() {
  final widget = {
    for (final MapEntry(:key, :value) in _sources(_widgetDir, '.kt').entries)
      key: _code(value),
  };
  final kotlin = {
    for (final MapEntry(:key, :value) in _sources(
      'android/app/src/main/kotlin',
      '.kt',
    ).entries)
      key: _code(value),
  };
  final dart = _sources('lib', '.dart');
  final manifest = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync();

  String file(String name) => widget['$_widgetDir/$name']!;

  test('the widget code is the expected set of files', () {
    expect(widget.keys.map((k) => k.split('/').last).toSet(), {
      'ArcProgressRenderer.kt',
      'ArcProgressWidgetProvider.kt',
      'ArcSnapshot.kt',
      'ArcWidgetContent.kt',
      'ArcWidgetSizing.kt',
      'AtomicSnapshotStore.kt',
      'MidnightAlarm.kt',
      'SerialRenderer.kt',
      'StrictJson.kt',
      'WidgetChannel.kt',
      'WidgetCommandCoordinator.kt',
      'WidgetCommands.kt',
      'WidgetFiles.kt',
      'WidgetJobs.kt',
    });
  });

  test('no widget code opens the database, the network or shared state', () {
    for (final api in <Pattern>[
      'SQLite',
      'sqlite',
      RegExp(r'\bRoom\b'),
      'SharedPreferences',
      'getExternal',
      'Environment.',
      'HttpURLConnection',
      'URL(',
      'Socket',
      'okhttp',
      'ContentResolver',
      'FlutterEngine(',
      'DartExecutor',
      'FlutterEngineGroup',
    ]) {
      expect(_filesMatching(widget, api), isEmpty, reason: '$api');
    }
  });

  test('only the store writes, renames or deletes widget files', () {
    for (final api in [
      'FileOutputStream',
      'writeBytes',
      'writeText',
      'renameTo',
      '.delete(',
      'createNewFile',
      'mkdirs',
    ]) {
      expect(
        _filesMatching(widget, api),
        everyElement('$_widgetDir/AtomicSnapshotStore.kt'),
        reason: api,
      );
    }
    // The store is built only by the coordinator's owner.
    expect(_filesMatching(kotlin, 'AtomicSnapshotStore('), {
      '$_widgetDir/AtomicSnapshotStore.kt',
      '$_widgetDir/WidgetJobs.kt',
    });
    // Renders read through the reader, which has no write method.
    expect(file('ArcProgressRenderer.kt'), contains('WidgetFileReader('));
    expect(
      file('ArcProgressRenderer.kt'),
      isNot(contains('AtomicSnapshotStore')),
    );
    expect(file('ArcProgressRenderer.kt'), isNot(contains('coordinator')));
    expect(file('SerialRenderer.kt'), isNot(contains('File')));
  });

  test('every render and alarm change goes through the one serial renderer '
      '(13E2 review, F2)', () {
    // Views reach the launcher only from the renderer's host.
    expect(_filesMatching(kotlin, 'updateAppWidget'), {
      '$_widgetDir/ArcProgressRenderer.kt',
    });
    // The alarm is scheduled or cancelled only by the host, which the
    // serial renderer calls under its lock.
    expect(
      _filesMatching(kotlin, RegExp(r'MidnightAlarm\.(schedule|cancel)')),
      {'$_widgetDir/ArcProgressRenderer.kt'},
    );
    final serial = file('SerialRenderer.kt');
    expect(
      RegExp(
        r'fun (renderAll|renderOne|instancesRemoved)\([^)]*\)[^=]*= synchronized\(lock\)',
      ).allMatches(serial).length,
      3,
    );
    // The provider and the coordinator never render or touch the alarm directly.
    final provider = file('ArcProgressWidgetProvider.kt');
    expect(provider, isNot(contains('MidnightAlarm.schedule')));
    expect(provider, isNot(contains('MidnightAlarm.cancel')));
    expect(provider, isNot(contains('updateAppWidget')));
    expect(
      file('WidgetCommandCoordinator.kt'),
      isNot(contains('AppWidgetManager')),
    );
  });

  test('the command marker is never created or deleted (13E3 owns it)', () {
    for (final name in widget.keys) {
      final code = widget[name]!;
      expect(
        RegExp(r'marker\.(delete|writeText|writeBytes|createNewFile|renameTo)')
            .hasMatch(code),
        isFalse,
        reason: name,
      );
    }
    expect(file('AtomicSnapshotStore.kt'), isNot(contains('marker')));
    expect(file('WidgetCommandCoordinator.kt'), isNot(contains('marker')));
  });

  test('no render token is generated, no command job exists', () {
    for (final api in [
      'SecureRandom',
      'UUID',
      'Base64',
      'renderToken =',
      'CommandJob',
      'WidgetActionReceiver',
    ]) {
      expect(_filesMatching(widget, api), isEmpty, reason: api);
    }
    expect(_filesMatching(dart, RegExp(r"'renderToken': (?!null)")), isEmpty);
  });

  test('PendingIntents are explicit and immutable', () {
    final pending = _filesMatching(widget, 'PendingIntent.get');
    expect(pending, {
      '$_widgetDir/ArcProgressRenderer.kt',
      '$_widgetDir/MidnightAlarm.kt',
    });
    for (final name in pending) {
      final code = widget[name]!;
      expect(code, contains('FLAG_IMMUTABLE'), reason: name);
      expect(code, isNot(contains('FLAG_MUTABLE')), reason: name);
      // Explicit: built from a class, never from an action alone.
      expect(
        RegExp(
          r'Intent\(\s*context,\s*\w+::class\.java\)|Intent\(context, \w+::class\.java\)',
        ).hasMatch(code),
        isTrue,
        reason: name,
      );
    }
    expect(
      file('ArcProgressRenderer.kt'),
      contains('MainActivity::class.java'),
    );
    expect(
      file('MidnightAlarm.kt'),
      contains('ArcProgressWidgetProvider::class.java'),
    );
  });

  test('one inexact, non-wakeup alarm; no exact or repeating alarm', () {
    final alarms = _filesMatching(kotlin, 'AlarmManager');
    expect(alarms, {'$_widgetDir/MidnightAlarm.kt'});
    final code = file('MidnightAlarm.kt');
    expect(code, contains('alarms.set(AlarmManager.RTC,'));
    for (final api in [
      'RTC_WAKEUP',
      'ELAPSED_REALTIME_WAKEUP',
      'setExact',
      'setAlarmClock',
      'setRepeating',
      'setInexactRepeating',
      'setAndAllowWhileIdle',
      'setWindow',
    ]) {
      expect(code, isNot(contains(api)), reason: api);
    }
  });

  test('the provider has no action and no new service, job or worker', () {
    for (final api in [
      'WorkManager',
      'JobScheduler',
      'Service()',
      'startService',
      'startForegroundService',
      'goAsync',
      'setOnClickFillInIntent',
      'setPendingIntentTemplate',
      'RemoteViewsService',
    ]) {
      expect(_filesMatching(widget, api), isEmpty, reason: api);
    }
    // One click target: the whole widget opens NextRep.
    final clicks = RegExp(r'setOnClickPendingIntent\(\s*R\.id\.(\w+)')
        .allMatches(file('ArcProgressRenderer.kt'))
        .map((m) => m[1])
        .toSet();
    expect(clicks, {'arc_root'});
  });

  test('the manifest declares the provider private, in the main process', () {
    final receiver = RegExp(
      r'<receiver\s[^>]*ArcProgressWidgetProvider[^>]*>(.*?)</receiver>',
      dotAll: true,
    ).firstMatch(manifest);
    expect(receiver, isNotNull);
    final tag = receiver![0]!;
    expect(tag, contains('android:exported="false"'));
    expect(tag, isNot(contains('android:process')));
    expect(tag, isNot(contains('android:permission')));
    expect(
      RegExp(r'<action android:name="([^"]+)"')
          .allMatches(tag)
          .map((m) => m[1])
          .toSet(),
      {
        'android.appwidget.action.APPWIDGET_UPDATE',
        'android.intent.action.TIME_SET',
        'android.intent.action.TIMEZONE_CHANGED',
      },
    );
    expect(
      '<action android:name="android.appwidget.action.APPWIDGET_UPDATE"'
          .allMatches(manifest)
          .length,
      1,
      reason: 'one widget provider (Quick Hydration is 13E3)',
    );
    expect(
      manifest,
      isNot(
        contains(
          '<uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"',
        ),
      ),
    );
    expect(manifest, isNot(contains('USE_EXACT_ALARM')));
  });

  test(
    'the widget info is home-screen only, never polled, never configured',
    () {
      final info = File(
        'android/app/src/main/res/xml/arc_progress_widget_info.xml',
      ).readAsStringSync().replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');
      expect(info, contains('android:widgetCategory="home_screen"'));
      expect(info, contains('android:updatePeriodMillis="0"'));
      expect(info, isNot(contains('android:configure')));
      expect(info, isNot(contains('keyguard')));
    },
  );

  test('the snapshot lives in noBackupFilesDir, never shared storage', () {
    expect(_filesMatching(kotlin, 'noBackupFilesDir'), {
      '$_widgetDir/WidgetJobs.kt',
      '$_widgetDir/ArcProgressRenderer.kt',
    });
    for (final api in ['filesDir', 'cacheDir', 'getDatabasePath']) {
      expect(
        _filesMatching(widget, RegExp('\\b$api\\b')),
        isEmpty,
        reason: api,
      );
    }
  });

  test('Dart only requests jobs: it never writes the snapshot', () {
    final dartCode = {for (final e in dart.entries) e.key: _code(e.value)};
    expect(_filesMatching(dartCode, 'snapshot.json'), isEmpty);
    expect(_filesMatching(dartCode, 'noBackup'), isEmpty);
    for (final api in ['dart:io', 'File(', 'path_provider']) {
      expect(
        _filesMatching({
          for (final e in dartCode.entries)
            if (e.key.contains('arc_widget')) e.key: e.value,
        }, api),
        isEmpty,
        reason: api,
      );
    }
    expect(_filesMatching(dart, "'com.nextrep.nextrep/widgets'"), {
      'lib/data/android_arc_widget.dart',
    });
    // 13E3 (A2): built once, by the engine's runtime.
    expect(_filesMatching(dart, 'AndroidArcWidgetPlatform('), {
      'lib/data/android_arc_widget.dart',
      'lib/app/runtime.dart',
    });
    // Destructive operations go through the invalidation wrapper.
    expect(_filesMatching(dartCode, 'withArcWidgetInvalidated('), {
      'lib/features/arc_restart/restart_actions.dart',
      'lib/features/backup/backup_controller.dart',
      'lib/features/summary/arc_removal.dart',
    });
    // The app's snapshot builder reads in one transaction (13E2 review,
    // § 7), and the builder itself writes nothing.
    expect(
      dart['lib/features/arc_widget/arc_widget_platform.dart'],
      contains(
        'together: (reads) => ref.read(appDatabaseProvider).transaction(reads)',
      ),
    );
    final builder =
        dartCode['lib/features/arc_widget/arc_widget_snapshot.dart']!;
    for (final api in [
      'insert',
      'update(',
      'delete(',
      'customStatement',
      'commitDay',
    ]) {
      expect(builder, isNot(contains(api)), reason: api);
    }
    // No domain service knows about widgets.
    expect(
      _filesMatching({
        for (final e in dart.entries)
          if (e.key.startsWith('lib/domain/')) e.key: e.value,
      }, RegExp('arc_widget|ArcWidget')),
      isEmpty,
    );
  });

  test('the channel carries only the documented methods', () {
    final channel = file('WidgetChannel.kt');
    final handler = channel.substring(
      channel.indexOf('override fun onMethodCall'),
      channel.indexOf('override fun build'),
    );
    final methods = RegExp(r'"(\w+)" ->')
        .allMatches(handler)
        .map((m) => m[1])
        .toSet();
    // 13E3 adds hostReady (Dart says whether commands can run).
    expect(methods, {'requestPublish', 'invalidate', 'release', 'hostReady'});
    // 13E3 adds runCommand and afterCommand (one Quick Hydration "+1").
    expect(
      RegExp(r'invokeMethod\(\s*"(\w+)"')
          .allMatches(channel)
          .map((m) => m[1])
          .toSet(),
      {'buildSnapshot', 'runCommand', 'afterCommand'},
    );
  });
}
