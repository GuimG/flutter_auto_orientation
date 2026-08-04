import 'package:flutter/services.dart';
import 'package:flutter_auto_orientation/flutter_auto_orientation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = MethodChannel('com.bejao.autoorientation/methods');

  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  group('method names', () {
    test('each mode sends its own platform method', () async {
      await AutoOrientation.landscapeLeftMode();
      await AutoOrientation.landscapeRightMode();
      await AutoOrientation.portraitUpMode();
      await AutoOrientation.portraitDownMode();
      await AutoOrientation.fullAutoMode();
      await AutoOrientation.setScreenOrientationUser();

      expect(calls.map((call) => call.method), [
        'setLandscapeLeft',
        'setLandscapeRight',
        'setPortraitUp',
        'setPortraitDown',
        'setAuto',
        'setScreenOrientationUser',
      ]);
    });

    test('modes without arguments send none', () async {
      await AutoOrientation.portraitUpMode();
      expect(calls.single.arguments, isNull);
    });
  });

  group('forceSensor', () {
    test('defaults to false', () async {
      await AutoOrientation.landscapeAutoMode();
      await AutoOrientation.portraitAutoMode();
      await AutoOrientation.landscapeMode();

      for (final call in calls) {
        expect(call.arguments, {'forceSensor': false}, reason: call.method);
      }
    });

    test('is forwarded when set', () async {
      await AutoOrientation.landscapeAutoMode(forceSensor: true);
      expect(calls.single.arguments, {'forceSensor': true});
    });
  });

  group('landscapeMode vs landscapeAutoMode', () {
    test('are distinct platform methods', () async {
      await AutoOrientation.landscapeAutoMode();
      await AutoOrientation.landscapeMode();

      expect(calls.map((call) => call.method), [
        'setLandscapeAuto',
        'setLandscape',
      ]);
    });
  });

  group('error handling', () {
    test('a missing implementation is a no-op, not a crash', () async {
      messenger.setMockMethodCallHandler(channel, null);
      await expectLater(AutoOrientation.portraitUpMode(), completes);
    });

    test('other platform errors still surface', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(code: 'no_activity', message: 'detached');
      });

      await expectLater(
        AutoOrientation.portraitUpMode(),
        throwsA(isA<PlatformException>()),
      );
    });
  });
}
