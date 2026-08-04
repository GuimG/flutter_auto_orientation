package com.bejao.autoorientation

import android.app.Activity
import android.content.pm.ActivityInfo
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Sets the host Activity's requested orientation.
 *
 * On Android this is largely what `SystemChrome.setPreferredOrientations`
 * already does — Flutter's `PlatformPlugin` calls `setRequestedOrientation`
 * unconditionally — so this exists mainly for parity with the iOS side, where
 * the engine skips redundant requests.
 */
class FlutterAutoOrientationPlugin :
    FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler {

    private companion object {
        const val CHANNEL_NAME = "com.bejao.autoorientation/methods"
    }

    private var channel: MethodChannel? = null
    private var activity: Activity? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(binding.binaryMessenger, CHANNEL_NAME).also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        // `forceSensor` overrides the user's rotation lock. Without it the
        // USER_* variants leave a locked device where it is.
        val forceSensor = call.argument<Boolean>("forceSensor") ?: false

        val orientation = when (call.method) {
            // Flutter's DeviceOrientation.landscapeLeft maps to Android's
            // REVERSE_LANDSCAPE, not LANDSCAPE. This inversion is intentional
            // and matches both `auto_orientation` and the Flutter engine.
            "setLandscapeLeft" -> ActivityInfo.SCREEN_ORIENTATION_REVERSE_LANDSCAPE
            "setLandscapeRight" -> ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
            "setPortraitUp" -> ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
            "setPortraitDown" -> ActivityInfo.SCREEN_ORIENTATION_REVERSE_PORTRAIT

            "setPortraitAuto" ->
                if (forceSensor) ActivityInfo.SCREEN_ORIENTATION_SENSOR_PORTRAIT
                else ActivityInfo.SCREEN_ORIENTATION_USER_PORTRAIT

            // `setLandscape` and `setLandscapeAuto` differ only on iOS.
            "setLandscapeAuto", "setLandscape" ->
                if (forceSensor) ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
                else ActivityInfo.SCREEN_ORIENTATION_USER_LANDSCAPE

            "setAuto" -> ActivityInfo.SCREEN_ORIENTATION_FULL_USER
            "setScreenOrientationUser" -> ActivityInfo.SCREEN_ORIENTATION_USER

            else -> {
                result.notImplemented()
                return
            }
        }

        val activity = this.activity
        if (activity == null) {
            result.error(
                "no_activity",
                "Cannot set the orientation without an attached Activity.",
                null,
            )
            return
        }

        activity.requestedOrientation = orientation
        result.success(null)
    }
}
