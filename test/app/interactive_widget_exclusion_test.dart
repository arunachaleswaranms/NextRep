import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Phase 13I-B: the interactive "+1" widget is not in the app. Not behind a
/// flag or a hidden setting: its receiver, its command, its token, its
/// headless start and its channel methods are gone from the production
/// sources, so there is nothing to switch on. The APK is checked as well
/// (tool/release/android_component_audit.dart and CI's dex search).
Map<String, String> _sources() => {
  for (final root in ['lib', 'android/app/src/main'])
    for (final file in Directory(root).listSync(recursive: true))
      if (file is File &&
          RegExp(r'\.(dart|kt|java|xml|pro)$').hasMatch(file.path))
        file.path: file.readAsStringSync(),
  'android/app/build.gradle.kts': File('android/app/build.gradle.kts')
      .readAsStringSync(),
};

void main() {
  final sources = _sources();

  test('the sources are read (the search is not blind)', () {
    expect(sources.length, greaterThan(200));
    expect(
      sources.entries.where((e) => e.value.contains('OPEN_WATER')),
      isNotEmpty,
    );
  });

  test('no name of the interactive path is left', () {
    for (final name in [
      'WidgetActionReceiver',
      'ACTION_LOG_GLASS',
      'LOG_GLASS',
      'WidgetCommand(',
      'RenderTokens',
      'CommandOutcome',
      'CommandResult',
      'QuickHydrationCommand',
      'runWidgetCommand',
      'afterWidgetCommand',
      'runCommand',
      'afterCommand',
      'hostReady',
      'ensureFromWorker',
      'HEADLESS_ARG',
      'nextrep-headless',
      'WaterNotice',
      'loggingIds',
    ]) {
      expect(
        [
          for (final MapEntry(:key, :value) in sources.entries)
            if (value.contains(name)) key,
        ],
        isEmpty,
        reason: name,
      );
    }
  });

  test('tracking is written only from the app’s own screens', () {
    // Who calls the tracking service: Today's controller and the services
    // built on it, never the widget, the engine or app start-up code.
    final callers = {
      for (final MapEntry(:key, :value) in sources.entries)
        if (key.endsWith('.dart') &&
            RegExp(
              r'habitTrackingServiceProvider\)\s*\.perform\(|'
              r'_tracking\s*\.perform\(|\.perform\(\s*habitId:',
            ).hasMatch(value))
          key,
    };
    expect(callers, {'lib/features/today/today_controller.dart'});
  });

  test('the guarded render version has no production caller; its shared '
      'code is unchanged and still tested', () {
    final users = {
      for (final MapEntry(:key, :value) in sources.entries)
        if (value.contains('RenderVersion(') || value.contains('CommitStage('))
          key,
    };
    expect(
      users.difference({
        'lib/domain/progress/commit_stage.dart',
        'lib/domain/progress/habit_tracking_service.dart',
        'lib/domain/progress/progress_repository.dart',
        'lib/data/drift_progress_repository.dart',
      }),
      isEmpty,
    );
  });
}
