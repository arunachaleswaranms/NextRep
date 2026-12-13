import 'dart:async';

import 'package:drift/isolate.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/core/database/app_database.dart';
import 'package:nextrep/data/android_arc_widget.dart';
import 'package:nextrep/features/arc_widget/quick_hydration_command.dart';

/// Phase 13E3 review, F3: what a reply from Dart proves.
///
/// The coordinator recovers a marker in the same process only after Dart
/// replied to `runCommand` (or a later process). That is safe only if
/// every reply, including an error, is sent after the command's
/// transaction has ended (COMMIT, or ROLLBACK), and if a recovery build on
/// the same engine reads after it. Both run here on a database served from
/// a background isolate, as `driftDatabase` does on the device.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(AndroidArcWidgetPlatform.channelName);
  late DriftIsolate isolate;
  late AppDatabase db;
  late AndroidArcWidgetPlatform bridge;

  setUp(() async {
    isolate = await DriftIsolate.spawn(NativeDatabase.memory);
    db = AppDatabase(await isolate.connect(singleClientMode: true));
    await db.customStatement('CREATE TABLE probe (v INTEGER NOT NULL)');
    await db.customStatement('INSERT INTO probe VALUES (3)');
    bridge = AndroidArcWidgetPlatform();
  });

  tearDown(() async {
    await db.close();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Future<int> value() async =>
      (await db.customSelect('SELECT v FROM probe').getSingle()).read<int>('v');

  /// Kotlin's `runCommand`, as the platform would deliver it; the future
  /// completes with the reply envelope when Dart sends one.
  Future<ByteData?> runCommand() {
    final reply = Completer<ByteData?>();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(
            const MethodCall('runCommand', <String, Object?>{}),
          ),
          reply.complete,
        );
    return reply.future;
  }

  test('a committed transaction: no reply until COMMIT has ended, and a '
      'build on the same connection reads only after it', () async {
    final gate = Completer<void>();
    final inside = Completer<void>();
    bridge.commands = (_) async {
      await db.transaction(() async {
        await db.customStatement('UPDATE probe SET v = v + 1');
        inside.complete();
        await gate.future;
      });
      return const CommandResult(CommandOutcome.committed, 'committed');
    };
    var replied = false;
    final reply = runCommand().whenComplete(() => replied = true);
    await inside.future;
    // A recovery build asked now (same engine, same connection).
    var read = -1;
    final build = value().then((v) => read = v);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(replied, isFalse, reason: 'Dart is still in the transaction');
    expect(read, -1, reason: 'the read waits for the transaction');
    gate.complete();
    final envelope = await reply;
    await build;
    expect(read, 4);
    expect(channel.codec.decodeEnvelope(envelope!), {
      'outcome': 'committed',
      'reason': 'committed',
    });
  });

  test('a transaction that throws: the error reply (Kotlin: Lost, a '
      'reply) comes only after ROLLBACK, and nothing stays written', () async {
    final gate = Completer<void>();
    final inside = Completer<void>();
    bridge.commands = (_) async {
      await db.transaction(() async {
        await db.customStatement('UPDATE probe SET v = v + 1');
        inside.complete();
        await gate.future;
        if (gate.isCompleted) throw StateError('unexplained');
      });
      return const CommandResult(CommandOutcome.committed, 'committed');
    };
    var replied = false;
    final reply = runCommand().whenComplete(() => replied = true);
    await inside.future;
    var read = -1;
    final build = value().then((v) => read = v);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(replied, isFalse);
    expect(read, -1);
    gate.complete();
    final envelope = await reply;
    await build;
    expect(read, 3, reason: 'rolled back before the reply');
    expect(
      () => channel.codec.decodeEnvelope(envelope!),
      throwsA(isA<PlatformException>()),
    );
  });

  test('before any container: notReady, and nothing is run', () async {
    bridge.commands = null;
    final envelope = await runCommand();
    expect(channel.codec.decodeEnvelope(envelope!), {'outcome': 'notReady'});
    expect(await value(), 3);
  });
}
