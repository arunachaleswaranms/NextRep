import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Phases 13E2 and 13E3: static checks of the widgets' boundaries
/// (ANDROID_WIDGET_SPEC § 5, § 6, § 8). The runtime behaviour is covered by
/// the JVM tests (android/app/src/test/.../widget) and the Dart tests in
/// test/features/arc_widget and test/app; these keep the source from
/// growing what the spec doesn't allow. 13E3 adds Quick Hydration: its
/// provider, its action receiver, the render token and the command
/// marker, each confined to the files that own it.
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
      'ConfigurationRerender.kt',
      'MidnightAlarm.kt',
      'QuickHydrationContent.kt',
      'QuickHydrationViews.kt',
      'QuickHydrationWidgetProvider.kt',
      'SerialRenderer.kt',
      'StrictJson.kt',
      'WidgetActionReceiver.kt',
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
      // android.os.Environment (shared storage), not CommandEnvironment.
      RegExp(r'(?<!Command)Environment\.'),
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
    // Views reach the launcher only from the renderer's host: Arc
    // Progress's views directly, Quick Hydration's through its views
    // builder, which only that host calls.
    expect(_filesMatching(kotlin, 'updateAppWidget'), {
      '$_widgetDir/ArcProgressRenderer.kt',
      '$_widgetDir/QuickHydrationViews.kt',
    });
    expect(_filesMatching(kotlin, 'QuickHydrationViews.deliver('), {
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
    // The providers, the receiver and the coordinator never render or
    // touch the alarm directly.
    for (final name in [
      'ArcProgressWidgetProvider.kt',
      'QuickHydrationWidgetProvider.kt',
      'WidgetActionReceiver.kt',
    ]) {
      final code = file(name);
      expect(code, isNot(contains('MidnightAlarm.schedule')), reason: name);
      expect(code, isNot(contains('MidnightAlarm.cancel')), reason: name);
      expect(code, isNot(contains('updateAppWidget')), reason: name);
      expect(
        code,
        isNot(contains('QuickHydrationViews.deliver')),
        reason: name,
      );
    }
    expect(
      file('WidgetCommandCoordinator.kt'),
      isNot(contains('AppWidgetManager')),
    );
  });

  test('a configuration change only re-renders (13E3 review, F4)', () {
    final code = file('ConfigurationRerender.kt');
    // Its one action: the serial renderer's renderAll.
    expect(
      code,
      contains('ArcProgressRenderer.renderAll(app, "configuration")'),
    );
    for (final api in [
      'NextRepEngine',
      'coordinator',
      'WidgetJobs',
      'requestPublish',
      'enqueue',
      'Store',
      'marker',
      'AlarmManager',
      'Handler',
      'postDelayed',
      'schedule',
      'Thread.sleep',
    ]) {
      expect(code, isNot(contains(api)), reason: api);
    }
    // Installed only by the two render paths a process starts with.
    expect(_filesMatching(kotlin, 'ConfigurationRerender.install('), {
      '$_widgetDir/ArcProgressRenderer.kt',
      '$_widgetDir/WidgetJobs.kt',
    });
  });

  test('only coordinator jobs write or delete the command marker (13E3, '
      'M1, M4, M6)', () {
    // Never directly on the file: only through the store's two methods…
    for (final name in widget.keys) {
      final code = widget[name]!;
      expect(
        RegExp(r'marker\.(delete|writeText|writeBytes|createNewFile|renameTo)')
            .hasMatch(code),
        isFalse,
        reason: name,
      );
    }
    // …which only the coordinator calls. Renders, providers, the
    // receiver, the alarm, time changes and engine start-up never do.
    expect(_filesMatching(kotlin, RegExp(r'\b(writeMarker|deleteMarker)\(')), {
      '$_widgetDir/AtomicSnapshotStore.kt',
      '$_widgetDir/WidgetCommandCoordinator.kt',
    });
    // Renders only ask whether one exists.
    expect(file('ArcProgressRenderer.kt'), contains('reader.marker()'));
  });

  test('render tokens come only from the coordinator, never from Dart', () {
    expect(_filesMatching(widget, 'SecureRandom'), {
      '$_widgetDir/WidgetCommands.kt',
    });
    // Defined in WidgetCommands.kt; called only by the coordinator.
    expect(_filesMatching(kotlin, 'RenderTokens.next('), {
      '$_widgetDir/WidgetCommandCoordinator.kt',
    });
    for (final api in [
      'UUID',
      'java.util.Random',
      'kotlin.random',
      'Math.random',
    ]) {
      expect(_filesMatching(widget, api), isEmpty, reason: api);
    }
    // Dart's builder never sets one; the coordinator assigns it at publish.
    expect(_filesMatching(dart, RegExp(r"'renderToken': (?!null)")), isEmpty);
  });

  test('PendingIntents are explicit and immutable', () {
    final pending = _filesMatching(widget, 'PendingIntent.get');
    expect(pending, {
      '$_widgetDir/ArcProgressRenderer.kt',
      '$_widgetDir/MidnightAlarm.kt',
      '$_widgetDir/QuickHydrationViews.kt',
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
    // "+1" (H1, H3): an explicit broadcast to the action receiver with a
    // fixed action, immutable, replacing the instance's previous one
    // (FLAG_CANCEL_CURRENT, never FLAG_UPDATE_CURRENT), per instance.
    final water = file('QuickHydrationViews.kt');
    expect(
      water,
      contains('Intent(context, WidgetActionReceiver::class.java)'),
    );
    expect(water, contains('.setAction(ACTION_LOG_GLASS)'));
    expect(
      water,
      contains(
        'PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_CANCEL_CURRENT',
      ),
    );
    expect(water, isNot(contains('FLAG_UPDATE_CURRENT')));
    expect(water, isNot(contains('getActivity')));
    expect(water, isNot(contains('getService')));
    expect(
      RegExp(r'PendingIntent\.getBroadcast\(\s*context,\s*(\w+(\.\w+)?),')
          .allMatches(water)
          .map((m) => m[1])
          .toSet(),
      {'command.widgetId', 'id'},
      reason: 'request code = the instance id',
    );
    expect(
      water,
      contains(
        'const val ACTION_LOG_GLASS = "com.nextrep.nextrep.widget.action.LOG_GLASS"',
      ),
    );
    // The receiver sends nothing and starts no activity.
    final receiver = file('WidgetActionReceiver.kt');
    for (final api in ['PendingIntent', 'startActivity', 'sendBroadcast']) {
      expect(receiver, isNot(contains(api)), reason: api);
    }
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

  test('no new service, job or worker; the only action is "+1"', () {
    for (final api in [
      'WorkManager',
      'JobScheduler',
      'Service()',
      'startService',
      'startForegroundService',
      'setOnClickFillInIntent',
      'setPendingIntentTemplate',
      'RemoteViewsService',
    ]) {
      expect(_filesMatching(widget, api), isEmpty, reason: api);
    }
    // Only the action receiver takes its broadcast asynchronously.
    expect(_filesMatching(widget, 'goAsync'), {
      '$_widgetDir/WidgetActionReceiver.kt',
    });
    // Arc Progress: one click target, the whole widget opens NextRep.
    Set<String?> clicks(String name) =>
        RegExp(r'setOnClickPendingIntent\(\s*R\.id\.(\w+)')
            .allMatches(file(name))
            .map((m) => m[1])
            .toSet();
    expect(clicks('ArcProgressRenderer.kt'), {'arc_root'});
    // Quick Hydration: the widget opens NextRep; the button logs a glass.
    expect(clicks('QuickHydrationViews.kt'), {'water_root', 'water_button'});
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
      2,
      reason: 'two widget providers: Arc Progress and Quick Hydration',
    );
    // Quick Hydration's provider: private, main process, the widget
    // host's update only (time changes reach it through Arc Progress's).
    final water = RegExp(
      r'<receiver\s[^>]*QuickHydrationWidgetProvider[^>]*>(.*?)</receiver>',
      dotAll: true,
    ).firstMatch(manifest);
    expect(water, isNotNull);
    final waterTag = water![0]!;
    expect(waterTag, contains('android:exported="false"'));
    expect(waterTag, isNot(contains('android:process')));
    expect(waterTag, isNot(contains('android:permission')));
    expect(
      RegExp(r'<action android:name="([^"]+)"')
          .allMatches(waterTag)
          .map((m) => m[1])
          .toSet(),
      {'android.appwidget.action.APPWIDGET_UPDATE'},
    );
    expect(
      waterTag,
      contains('android:resource="@xml/quick_hydration_widget_info"'),
    );
    // The action receiver: private, main process, no intent filter.
    final action = RegExp(r'<receiver\s[^>]*WidgetActionReceiver[^>]*/>')
        .firstMatch(manifest);
    expect(action, isNotNull, reason: 'a self-closing tag: no intent filter');
    expect(action![0], contains('android:exported="false"'));
    expect(action[0], isNot(contains('android:process')));
    expect(
      RegExp(r'<receiver\s[^>]*WidgetActionReceiver')
          .allMatches(manifest)
          .length,
      1,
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
    'the widget infos are home-screen only, never polled, never configured',
    () {
      for (final name in [
        'arc_progress_widget_info.xml',
        'quick_hydration_widget_info.xml',
      ]) {
        final info = File('android/app/src/main/res/xml/$name')
            .readAsStringSync()
            .replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');
        expect(
          info,
          contains('android:widgetCategory="home_screen"'),
          reason: name,
        );
        expect(info, contains('android:updatePeriodMillis="0"'), reason: name);
        expect(info, isNot(contains('android:configure')), reason: name);
        expect(info, isNot(contains('keyguard')), reason: name);
      }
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
