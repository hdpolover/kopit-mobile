import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopit/core/services/ime_setup_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const service = ImeSetupService();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void mock(Future<Object?>? Function(MethodCall call)? handler) {
    messenger.setMockMethodCallHandler(ImeSetupService.channel, handler);
  }

  tearDown(() => mock(null));

  test('isImeEnabled returns true when native reports enabled', () async {
    mock((call) async {
      expect(call.method, 'isImeEnabled');
      return true;
    });
    expect(await service.isImeEnabled(), isTrue);
  });

  test('isImeSelected returns false when native reports false', () async {
    mock((_) async => false);
    expect(await service.isImeSelected(), isFalse);
  });

  test('isImeEnabled returns false on PlatformException', () async {
    mock((_) async => throw PlatformException(code: 'ERR'));
    expect(await service.isImeEnabled(), isFalse);
  });

  test('openImeSettings invokes the native method', () async {
    final calls = <String>[];
    mock((call) async {
      calls.add(call.method);
      return null;
    });
    await service.openImeSettings();
    expect(calls, ['openImeSettings']);
  });

  test('showImePicker swallows MissingPluginException', () async {
    // No mock handler registered -> MissingPluginException; must not throw.
    await service.showImePicker();
  });
}
