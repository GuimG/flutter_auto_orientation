# flutter_auto_orientation

Force the device to rotate to a given orientation, immediately.

A drop-in replacement for [`auto_orientation`], built for Flutter 3.44+ and
Swift Package Manager.

## Why this exists

Two reasons. The obvious one: `auto_orientation` ships no `Package.swift`, so
it blocks the SPM migration.

The less obvious one is that most of what it does is already in Flutter. Worth
knowing before you reach for it:

**On Android it is redundant.** `PlatformChannel.decodeOrientations` maps
`[landscapeLeft, landscapeRight]` to `SCREEN_ORIENTATION_USER_LANDSCAPE` and
`[portraitUp]` to `SCREEN_ORIENTATION_PORTRAIT` — the same constants this
plugin sets — and `PlatformPlugin` applies them with `setRequestedOrientation`
unconditionally. If Android is all you target, `SystemChrome` alone is enough.

**On iOS there is exactly one gap.** `FlutterViewController` already issues the
modern `requestGeometryUpdate` on iOS 16+, with the legacy path below. But it
is guarded:

```objc
// FlutterViewController.mm — performOrientationUpdate:
if (new_preferences != self.orientationPreferences) { ... }
```

Re-asserting a mask the app already asked for does nothing, so the device stays
wherever the user physically turned it. This plugin issues the request without
the comparison. That is the whole of its job.

Use both together — `SystemChrome` to declare what is allowed, this to snap to
it:

```dart
await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
await AutoOrientation.portraitUpMode();
```

## Install

```yaml
dependencies:
  flutter_auto_orientation:
    git:
      url: https://github.com/GuimG/flutter_auto_orientation.git
```

Minimum deployment targets: **iOS 13.0**, **Android SDK 21**. No permissions,
no manifest entries.

Every orientation you request must also be listed in
`ios/Runner/Info.plist` under `UISupportedInterfaceOrientations`, otherwise
UIKit rejects the request and the plugin logs
`rotation request rejected: …` to the device console.

## API

| Method | iOS | Android |
| --- | --- | --- |
| `landscapeLeftMode()` | `.landscapeLeft` | `REVERSE_LANDSCAPE` |
| `landscapeRightMode()` | `.landscapeRight` | `LANDSCAPE` |
| `portraitUpMode()` | `.portrait` | `PORTRAIT` |
| `portraitDownMode()` | `.portraitUpsideDown` | `REVERSE_PORTRAIT` |
| `portraitAutoMode()` | `.portrait` | `USER_PORTRAIT` |
| `landscapeAutoMode()` | `.landscapeRight` ⚠️ | `USER_LANDSCAPE` |
| `landscapeMode()` † | `.landscape` | `USER_LANDSCAPE` |
| `fullAutoMode()` | `.all` | `FULL_USER` |
| `setScreenOrientationUser()` | `.all` | `USER` |

⚠️ `landscapeAutoMode()` snaps to landscape-*right* specifically on iOS despite
its name. That is what `auto_orientation` did, so it is preserved here to keep
existing call sites behaving identically.

† `landscapeMode()` is new: `landscapeAutoMode()` without that quirk, letting
iOS pick the side that matches how the device is being held.

`forceSensor: true` on the `Auto` variants overrides the user's rotation lock
on Android (`SENSOR_*` instead of `USER_*`). It has no effect on iOS.

Flutter's `DeviceOrientation.landscapeLeft` corresponds to Android's
`REVERSE_LANDSCAPE`, not `LANDSCAPE`. The inversion in the table above is
deliberate and matches both the original plugin and the Flutter engine.

## Differences from `auto_orientation` 2.3.1

- **Methods actually complete.** The old iOS implementation ended every call
  with `result(FlutterMethodNotImplemented)`, which reaches Dart as a
  `MissingPluginException` — which its own Dart layer then swallowed. Errors
  were structurally invisible. Calls now return normally, and a genuine failure
  (no attached Activity, no window scene) surfaces as a `PlatformException`.
- **No double reply on Android.** The old `onMethodCall` called
  `result.notImplemented()` and then fell through to `result.success(null)`,
  which throws on the platform side for any unrecognised method.
- **Return types.** `static landscapeLeftMode() async` returned `dynamic`;
  everything is `Future<void>` now.
- **`setNeedsUpdateOfSupportedInterfaceOrientations` is called** before the
  geometry request, so UIKit does not reject a request that falls outside the
  mask the root view controller last reported.
- **The scene lookup picks the foreground-active window scene** rather than
  `connectedScenes.first`, which is unordered.
- **`landscapeMode()` added**; see above.
- **Dropped:** the `Build.VERSION_CODES.JELLY_BEAN_MR2` branches. Minimum SDK
  is 21.

## License

MIT. The public API is a clean-room reimplementation of [`auto_orientation`],
also MIT.

[`auto_orientation`]: https://pub.dev/packages/auto_orientation
