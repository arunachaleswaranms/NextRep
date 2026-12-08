import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/data/android_system_settings.dart';
import 'package:nextrep/domain/settings/system_settings.dart';

/// Phase 13D, J3 and J4: the Dart side of the settings-page bridge. It
/// sends no argument (the native side fixes the page and the package), and
/// any failure reads as "didn't open" without throwing into the UI.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.nextrep.nextrep/system_settings');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;

  void answer(Object? Function(MethodCall call) handler) {
    calls = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return handler(call);
    });
  }

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  const settings = AndroidSystemSettings();

  test('each action is one call by name, with no arguments', () async {
    answer((_) => true);
    expect(settings.supported, isTrue);
    expect(await settings.openNotificationSettings(), isTrue);
    expect(await settings.openAppSettings(), isTrue);
    expect(await settings.notificationPromptAvailable(), isTrue);
    expect(
      [for (final c in calls) c.method],
      [
        'openNotificationSettings',
        'openAppSettings',
        'notificationPromptAvailable',
      ],
    );
    expect([for (final c in calls) c.arguments], [null, null, null]);
  });

  test('a page that could not open is reported as not opened', () async {
    answer((_) => false);
    expect(await settings.openNotificationSettings(), isFalse);
    expect(await settings.openAppSettings(), isFalse);
    expect(await settings.notificationPromptAvailable(), isFalse);
  });

  test('a platform error never throws: nothing opened; a prompt is '
      'assumed possible (the rationale then promises nothing false: the '
      'switch still asks and its refusal is handled)', () async {
    answer((_) => throw PlatformException(code: 'boom'));
    expect(await settings.openNotificationSettings(), isFalse);
    expect(await settings.openAppSettings(), isFalse);
    expect(await settings.notificationPromptAvailable(), isTrue);
  });

  test('a missing native side (an older engine, a test) reads the same', () {
    messenger.setMockMethodCallHandler(channel, null);
    expect(settings.openNotificationSettings(), completion(isFalse));
    expect(settings.openAppSettings(), completion(isFalse));
  });

  test('an unexpected answer is not taken as success', () async {
    answer((_) => 'yes');
    expect(await settings.openNotificationSettings(), isFalse);
    expect(await settings.openAppSettings(), isFalse);
  });

  test('elsewhere nothing can be opened', () async {
    const none = UnsupportedSystemSettings();
    expect(none.supported, isFalse);
    expect(await none.openNotificationSettings(), isFalse);
    expect(await none.openAppSettings(), isFalse);
  });
}
