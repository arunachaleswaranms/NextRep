import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/app_restart.dart';
import 'package:nextrep/app/dependencies.dart';
import 'package:nextrep/app/draft_guard.dart';
import 'package:nextrep/app/runtime.dart';

/// Phase 13I-B, finding B-F1: an activity that attaches to the running
/// engine normally replaces the UI (`attachUi`, `launch: true`). When
/// "Open Water" brought it and unsaved input is held, the UI stays and the
/// request is gone. The real runtime, with Kotlin's side of the channel
/// played by the test. Nothing is drawn: only which UI stays is checked.
void main() {
  final binding = _NoUi();

  test('a new activity opened by Open Water keeps a held UI', () async {
    final messenger = binding.defaultBinaryMessenger;
    var waiting = false; // Kotlin's one Open Water request.
    var taken = 0;
    messenger.setMockMethodCallHandler(NextRepRuntime.engineChannel, (
      call,
    ) async {
      if (call.method != 'takeOpenWater') return null;
      final request = waiting;
      waiting = false;
      if (request) taken++;
      return request;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(
        NextRepRuntime.engineChannel,
        null,
      ),
    );

    // The runtime opens its real database by itself, in a folder it asks a
    // plugin for. Here the folder is the test's own, and the test waits
    // until the database is open and closes it at the end. Otherwise the
    // missing plugin's error could arrive after the test had passed.
    final folder = Directory.systemTemp.createTempSync('open_water_attach');
    addTearDown(() => folder.deleteSync(recursive: true));
    const paths = MethodChannel('plugins.flutter.io/path_provider');
    messenger.setMockMethodCallHandler(paths, (_) async => folder.path);
    addTearDown(() => messenger.setMockMethodCallHandler(paths, null));

    final runtime = NextRepRuntime(android: true);
    await runtime.start();
    final container = runtime.container!;
    final database = container.read(appDatabaseProvider);
    addTearDown(database.close);
    addTearDown(container.dispose);
    await database.customSelect('SELECT 1').get();
    Object epoch() => container.read(appEpochProvider);
    Future<void> attach({required bool openWater}) async {
      waiting = openWater;
      final call = NextRepRuntime.engineChannel.codec.encodeMethodCall(
        const MethodCall('attachUi', {'launch': true}),
      );
      await messenger.handlePlatformMessage(
        NextRepRuntime.engineChannel.name,
        call,
        (_) {},
      );
    }

    final guard = container.read(draftGuardProvider);
    final save = Completer<void>();
    final held = guard.during(save.future);
    final before = epoch();

    await attach(openWater: true);
    expect(epoch(), before, reason: 'the UI with the unsaved input stays');
    expect(taken, 1, reason: 'the request was taken, so nothing waits');

    // Any other launch replaces the UI, as before 13I-B.
    await attach(openWater: false);
    final relaunched = epoch();
    expect(relaunched, isNot(before));

    save.complete();
    await held;
    await attach(openWater: true);
    expect(epoch(), isNot(relaunched), reason: 'nothing held: a fresh UI');
    expect(taken, 2);
  });
}

/// Never builds what the runtime runs, which would need the plugins.
final class _NoUi extends AutomatedTestWidgetsFlutterBinding {
  @override
  void scheduleAttachRootWidget(Widget rootWidget) {}

  @override
  void scheduleWarmUpFrame() {}
}
