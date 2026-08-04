import 'package:flutter/services.dart';

/// Forces the device to rotate to a given orientation.
///
/// This is *not* a replacement for [SystemChrome.setPreferredOrientations] —
/// it is the nudge that makes the rotation happen right now.
///
/// `SystemChrome.setPreferredOrientations` declares which orientations the app
/// allows, and Flutter's engine does ask the system to rotate as a side
/// effect. On iOS, though, that request is skipped when the requested mask is
/// unchanged:
///
/// ```objc
/// // FlutterViewController.mm
/// if (new_preferences != self.orientationPreferences) { ... }
/// ```
///
/// So re-asserting an orientation the app has already asked for does nothing,
/// and the device stays wherever the user physically turned it. The methods
/// here issue the platform rotation request unconditionally.
///
/// Use both together: `setPreferredOrientations` to declare what is allowed,
/// then one of these to snap to it.
///
/// ```dart
/// await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
/// await AutoOrientation.portraitUpMode();
/// ```
abstract final class AutoOrientation {
  static const MethodChannel _channel = MethodChannel(
    'com.bejao.autoorientation/methods',
  );

  /// Rotate to landscape with the home button on the left.
  static Future<void> landscapeLeftMode() => _invoke('setLandscapeLeft');

  /// Rotate to landscape with the home button on the right.
  static Future<void> landscapeRightMode() => _invoke('setLandscapeRight');

  /// Rotate to portrait, right way up.
  static Future<void> portraitUpMode() => _invoke('setPortraitUp');

  /// Rotate to portrait, upside down.
  static Future<void> portraitDownMode() => _invoke('setPortraitDown');

  /// Allow either portrait orientation and rotate to the one that matches how
  /// the device is being held.
  ///
  /// When [forceSensor] is false (the default) Android honours the user's
  /// rotation lock; pass true to override it.
  static Future<void> portraitAutoMode({bool forceSensor = false}) =>
      _invoke('setPortraitAuto', {'forceSensor': forceSensor});

  /// Allow either landscape orientation.
  ///
  /// **On iOS this snaps specifically to landscape-right**, which is what
  /// `auto_orientation` did and therefore what your app does today. If you
  /// would rather let iOS pick the side that matches how the device is being
  /// held, use [landscapeMode] instead. Android behaves the same either way.
  ///
  /// When [forceSensor] is false (the default) Android honours the user's
  /// rotation lock; pass true to override it.
  static Future<void> landscapeAutoMode({bool forceSensor = false}) =>
      _invoke('setLandscapeAuto', {'forceSensor': forceSensor});

  /// Allow either landscape orientation and let the platform pick the side
  /// that matches how the device is being held.
  ///
  /// Not part of the original `auto_orientation` API. This is [landscapeAutoMode]
  /// without its iOS quirk of always snapping to landscape-right.
  static Future<void> landscapeMode({bool forceSensor = false}) =>
      _invoke('setLandscape', {'forceSensor': forceSensor});

  /// Allow every orientation, honouring the user's rotation lock.
  static Future<void> fullAutoMode() => _invoke('setAuto');

  /// Hand orientation control back to the user's device settings.
  static Future<void> setScreenOrientationUser() =>
      _invoke('setScreenOrientationUser');

  static Future<void> _invoke(
    String method, [
    Map<String, Object?>? arguments,
  ]) async {
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // Swallowed so widget tests, and any platform without an
      // implementation, treat orientation control as a no-op rather than
      // throwing. Every other failure — no attached Activity, an orientation
      // the Info.plist forbids — still surfaces as a PlatformException.
    }
  }
}
