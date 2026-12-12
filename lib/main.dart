import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app/runtime.dart';
import 'core/errors/app_failure.dart';
import 'core/errors/error_reporter.dart';
import 'shared/widgets/release_error_panel.dart';

/// The app's entry point, run once per engine (13E3, A2). [args] holds
/// [headlessEntryArg] when a widget command started the engine with no
/// activity ([NextRepRuntime]); otherwise MainActivity started it.
Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    // In release, presentError would print the exception text to the
    // system log; the report below is enough.
    if (!kReleaseMode) FlutterError.presentError(details);
    ErrorReporter.report(
      UnexpectedFailure(
        'Flutter framework error',
        cause: details.exception,
        stackTrace: details.stack,
      ),
      context: 'flutter',
    );
  };
  // A widget that fails to build shows a calm, empty panel in release (not
  // Flutter's grey error box with exception text); the screen around it
  // keeps working.
  if (kReleaseMode) ErrorWidget.builder = (_) => const ReleaseErrorPanel();
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    ErrorReporter.report(toAppFailure(error, stackTrace), context: 'platform');
    return true;
  };

  final android = defaultTargetPlatform == TargetPlatform.android;
  await NextRepRuntime(
    android: android,
    headless: android && args.contains(headlessEntryArg),
  ).start();
}
