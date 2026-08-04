import Flutter
import UIKit

/// Issues an interface orientation request unconditionally.
///
/// Flutter's own `SystemChrome.setPreferredOrientations` ends up in
/// `FlutterViewController.performOrientationUpdate`, which short-circuits when
/// the requested mask matches the one already in effect:
///
/// ```objc
/// if (new_preferences != self.orientationPreferences) { ... }
/// ```
///
/// That is the right call for the engine — it avoids redundant geometry
/// updates — but it means an app cannot re-assert an orientation the user has
/// physically rotated away from. This plugin skips the comparison.
public class FlutterAutoOrientationPlugin: NSObject, FlutterPlugin {
    private static let channelName = "com.bejao.autoorientation/methods"

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(
            name: channelName,
            binaryMessenger: registrar.messenger()
        )
        registrar.addMethodCallDelegate(FlutterAutoOrientationPlugin(), channel: channel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let mask = Self.mask(for: call.method) else {
            result(FlutterMethodNotImplemented)
            return
        }

        if #available(iOS 16.0, *) {
            requestGeometryUpdate(to: mask, result: result)
        } else {
            requestLegacyRotation(to: call.method, result: result)
        }
    }

    // MARK: - Orientation mapping

    private static func mask(for method: String) -> UIInterfaceOrientationMask? {
        switch method {
        case "setLandscapeLeft":
            return .landscapeLeft
        case "setLandscapeRight":
            return .landscapeRight
        // `setLandscapeAuto` resolving to a single side rather than `.landscape`
        // is inherited from `auto_orientation`. It is preserved deliberately so
        // existing call sites keep behaving identically; `setLandscape` is the
        // version that lets iOS choose.
        case "setLandscapeAuto":
            return .landscapeRight
        case "setLandscape":
            return .landscape
        case "setPortraitUp", "setPortraitAuto":
            return .portrait
        case "setPortraitDown":
            return .portraitUpsideDown
        case "setAuto", "setScreenOrientationUser":
            return .all
        default:
            return nil
        }
    }

    private static func legacyOrientation(for method: String) -> UIInterfaceOrientation {
        switch method {
        case "setLandscapeLeft":
            return .landscapeLeft
        case "setLandscapeRight", "setLandscapeAuto", "setLandscape":
            return .landscapeRight
        case "setPortraitUp", "setPortraitAuto":
            return .portrait
        case "setPortraitDown":
            return .portraitUpsideDown
        default:
            return .unknown
        }
    }

    // MARK: - Applying

    @available(iOS 16.0, *)
    private func requestGeometryUpdate(
        to mask: UIInterfaceOrientationMask,
        result: @escaping FlutterResult
    ) {
        guard let scene = Self.activeWindowScene() else {
            result(
                FlutterError(
                    code: "no_window_scene",
                    message: "No active UIWindowScene to rotate.",
                    details: nil
                )
            )
            return
        }

        // The root view controller has to re-publish its supported
        // orientations first, otherwise UIKit rejects a request that falls
        // outside the mask it last reported.
        scene.keyWindow?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()

        scene.requestGeometryUpdate(.iOS(interfaceOrientations: mask)) { error in
            // Only called on failure, and the usual cause is an orientation the
            // app's Info.plist does not list under UISupportedInterfaceOrientations.
            NSLog(
                "flutter_auto_orientation: rotation request rejected: %@",
                error.localizedDescription
            )
        }

        // There is no success callback to wait for, so reply straight away.
        result(nil)
    }

    private func requestLegacyRotation(to method: String, result: @escaping FlutterResult) {
        let orientation = Self.legacyOrientation(for: method)
        guard orientation != .unknown else {
            result(nil)
            return
        }
        UIDevice.current.setValue(orientation.rawValue, forKey: "orientation")
        UIViewController.attemptRotationToDeviceOrientation()
        result(nil)
    }

    private static func activeWindowScene() -> UIWindowScene? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
    }
}
