package com.isc.mobimap.mobimapFlutter

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FragmentActivity: local_auth hiện BiometricPrompt qua fragment.
class MainActivity : FlutterFragmentActivity() {

    private val CUSTOM_NOTIF_CHANNEL = "com.learnflutter/custom_notification"
    private val LIVE_ACTIVITY_CHANNEL = "live_activity"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        CustomNotificationHelper.init(this)
        LiveActivityHelper.init(this)
        NativeBridgeDemo.register(this, flutterEngine)

        // Custom notification bridge (existing)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CUSTOM_NOTIF_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "showCustomNotification" -> {
                        val id      = call.argument<Int>("id") ?: 0
                        val title   = call.argument<String>("title") ?: ""
                        val body    = call.argument<String>("body") ?: ""
                        val payload = call.argument<String>("payload") ?: ""
                        CustomNotificationHelper.show(this, id, title, body, payload)
                        result.success(id)
                    }
                    else -> result.notImplemented()
                }
            }

        // Live Activity bridge
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, LIVE_ACTIVITY_CHANNEL)
            .setMethodCallHandler { call, result ->
                val args = call.arguments as? Map<*, *>
                when (call.method) {
                    "start" -> {
                        val title    = args?.get("title") as? String ?: ""
                        val subtitle = args?.get("subtitle") as? String ?: ""
                        LiveActivityHelper.start(this, title, subtitle)
                        // Return a fixed ID (Android không có dynamic activityId như iOS)
                        result.success("android_live_activity")
                    }
                    "update" -> {
                        val status   = args?.get("status") as? String ?: ""
                        val eta      = args?.get("eta") as? String ?: ""
                        val progress = ((args?.get("progress") as? Double ?: 0.0) * 100).toInt()
                        LiveActivityHelper.update(this, status, eta, progress)
                        result.success(null)
                    }
                    "end" -> {
                        LiveActivityHelper.end(this)
                        result.success(null)
                    }
                    "areEnabled" -> result.success(true)
                    else -> result.notImplemented()
                }
            }
    }
}
