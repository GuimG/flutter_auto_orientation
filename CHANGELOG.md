# Changelog

## 1.0.0

Initial release. A drop-in replacement for `auto_orientation: 2.3.1` targeting
Flutter 3.44+ with first-class Swift Package Manager support.

### Fixes carried over from the original

- iOS calls no longer end with `result(FlutterMethodNotImplemented)`, which
  surfaced in Dart as a `MissingPluginException` that the package's own Dart
  layer then swallowed — making every failure invisible.
- Android no longer calls `result.notImplemented()` and `result.success(null)`
  for the same unrecognised method, which throws on the platform side.
- `setNeedsUpdateOfSupportedInterfaceOrientations` is called before the
  geometry request, so UIKit does not reject a request outside the mask the
  root view controller last reported.
- The iOS window scene is chosen by activation state rather than taking
  `connectedScenes.first`, which has no defined order.
- Methods return `Future<void>` instead of `dynamic`.

### Additions

- `landscapeMode()` — `landscapeAutoMode()` without its iOS quirk of always
  snapping to landscape-right, so the platform picks the side matching how the
  device is being held.

### Deliberately unchanged

- `landscapeAutoMode()` still resolves to `.landscapeRight` on iOS. It is
  wrong for the name but it is what existing call sites expect; use
  `landscapeMode()` for the sane behaviour.
- The `landscapeLeft` → `REVERSE_LANDSCAPE` inversion on Android, which matches
  Flutter's own `DeviceOrientation` mapping.

### Removed

- `Build.VERSION_CODES.JELLY_BEAN_MR2` fallbacks. Minimum SDK is 21.
