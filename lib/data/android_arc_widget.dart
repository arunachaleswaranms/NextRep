import 'dart:async';

import 'package:flutter/services.dart';

import '../core/errors/app_failure.dart';
import '../core/errors/error_reporter.dart';
import '../features/arc_widget/arc_widget_platform.dart';
import '../features/arc_widget/quick_hydration_command.dart';

/// The Arc Progress widget bridge on Android: the method channel
/// `com.nextrep.nextrep/widgets` to the native `WidgetCommandCoordinator`
/// (ANDROID_WIDGET_SPEC § 5.3).
///
/// Dart → Kotlin: `requestPublish`, `invalidate` and `release`, each with
/// a short reason (a trigger name, never data); `invalidate` and `release`
/// also carry the hold's number; `hostReady` with the engine's state
/// (13E3: `ready`, or `needsUpdate` when H9 kept the database closed).
/// Kotlin → Dart: `buildSnapshot`, answered with the snapshot's JSON, or
/// `notReady` when nothing can build it; `runCommand` (13E3), one Quick
/// Hydration "+1", answered with its typed outcome; `afterCommand`
/// (13E3), the reminder reconcile and Today's re-read after a commit or an
/// unknown outcome. That is the whole surface.
final class AndroidArcWidgetPlatform implements ArcWidgetPlatform {
  AndroidArcWidgetPlatform({
    this._channel = const MethodChannel(channelName),
    this.invalidationTimeout = const Duration(seconds: 15),
  }) {
    _channel.setMethodCallHandler(_handle);
  }

  static const channelName = 'com.nextrep.nextrep/widgets';

  final MethodChannel _channel;

  /// The longest an invalidation may take before the destructive operation
  /// is refused. The coordinator runs it after any job in progress (a
  /// publication waits at most its own build timeout).
  final Duration invalidationTimeout;

  @override
  Future<String> Function()? builder;

  /// The engine's own builder (13E3, A2): set once the engine's container
  /// exists, with or without a routed app, so a publication after a
  /// headless command can build. A routed app's [builder] is used first;
  /// both read storage through the same providers.
  Future<String> Function()? engineBuilder;

  /// Runs one command (13E3); null until the engine's container exists.
  Future<CommandResult> Function(Map<Object?, Object?> args)? commands;

  /// What follows a commit or an unknown outcome (13E3, H10 steps 6–7).
  Future<void> Function(CommandOutcome outcome)? afterCommand;

  int _nextHold = 1;

  /// Tells the coordinator whether commands can run (13E3): `ready`, or
  /// `needsUpdate` (H9). Best effort: a coordinator that never hears it
  /// refuses commands as engine-unavailable.
  void hostReady({required bool needsUpdate}) => unawaited(
    _channel
        .invokeMethod<void>('hostReady', {
          'status': needsUpdate ? 'needsUpdate' : 'ready',
        })
        .catchError(_reportBestEffort),
  );

  @override
  void requestPublish(String reason) => unawaited(
    _channel
        .invokeMethod<void>('requestPublish', {'reason': reason})
        .catchError(_reportBestEffort),
  );

  @override
  Future<ArcWidgetHold> invalidate(String reason) async {
    final hold = ArcWidgetHold(_nextHold++, reason);
    try {
      final done = await _channel
          .invokeMethod<bool>('invalidate', {'reason': reason, 'hold': hold.id})
          .timeout(invalidationTimeout);
      if (done != true) {
        throw const PersistenceFailure('Widget snapshot was not invalidated');
      }
      return hold;
    } catch (error, stackTrace) {
      // A timed-out invalidation may still finish and take its hold:
      // release it, so publications don't stay held until the engine goes.
      // (Releasing a hold that was never taken does nothing.)
      release(hold);
      if (error is PersistenceFailure) rethrow;
      throw PersistenceFailure(
        'Widget snapshot could not be invalidated',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  void release(ArcWidgetHold hold) => unawaited(
    _channel
        .invokeMethod<void>('release', {'reason': hold.reason, 'hold': hold.id})
        .catchError(_reportBestEffort),
  );

  Future<Object?> _handle(MethodCall call) async {
    switch (call.method) {
      case 'buildSnapshot':
        return _build();
      case 'runCommand':
        return _run(call.arguments);
      case 'afterCommand':
        return _after(call.arguments);
    }
    throw MissingPluginException(call.method);
  }

  Future<Object?> _run(Object? arguments) async {
    final run = commands;
    if (run == null) return const {'outcome': 'notReady'};
    final args = arguments is Map ? arguments : const <Object?, Object?>{};
    return (await run(args)).toMap();
  }

  Future<Object?> _after(Object? arguments) async {
    final after = afterCommand;
    final name = arguments is Map ? arguments['outcome'] : null;
    final outcome = CommandOutcome.values.where((o) => o.name == name);
    if (after == null || outcome.isEmpty) return null;
    try {
      await after(outcome.single);
    } catch (error, stackTrace) {
      _reportBestEffort(error, stackTrace);
    }
    return null;
  }

  Future<Object?> _build() async {
    final build = builder ?? engineBuilder;
    if (build == null) return const {'outcome': 'notReady'};
    try {
      return {'outcome': 'ok', 'json': await build()};
    } catch (error, stackTrace) {
      // The coordinator writes nothing on an error: the previous snapshot
      // stays, dated.
      ErrorReporter.report(toAppFailure(error, stackTrace), context: 'widgets');
      return const {'outcome': 'failed'};
    }
  }

  void _reportBestEffort(Object error, StackTrace stackTrace) =>
      ErrorReporter.report(toAppFailure(error, stackTrace), context: 'widgets');
}
