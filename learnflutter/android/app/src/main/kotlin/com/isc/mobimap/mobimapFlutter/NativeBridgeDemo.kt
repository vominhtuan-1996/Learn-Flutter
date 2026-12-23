package com.isc.mobimap.mobimapFlutter

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.view.Gravity
import android.view.View
import android.widget.Button
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

/** Android side of lib/features/native_bridge: battery events and a native button. */
object NativeBridgeDemo {
    fun register(context: Context, engine: FlutterEngine) {
        EventChannel(engine.dartExecutor.binaryMessenger, "learnflutter/battery")
            .setStreamHandler(BatteryEvents(context.applicationContext))
        engine.platformViewsController.registry
            .registerViewFactory("learnflutter/native_button", NativeButtonFactory())
    }
}

private class BatteryEvents(private val context: Context) : EventChannel.StreamHandler {
    private var receiver: BroadcastReceiver? = null

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                val level = intent.getIntExtra(BatteryManager.EXTRA_LEVEL, 0)
                val scale = intent.getIntExtra(BatteryManager.EXTRA_SCALE, 100)
                val isCharging = intent.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0) != 0
                events.success(mapOf("percent" to level * 100 / scale, "isCharging" to isCharging))
            }
        }
        // Sticky: the current state arrives at once.
        context.registerReceiver(receiver, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
    }

    override fun onCancel(arguments: Any?) {
        receiver?.let(context::unregisterReceiver)
        receiver = null
    }
}

private class NativeButtonFactory : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        val label = (args as? Map<*, *>)?.get("label") as? String ?: ""
        var taps = 0
        val button = Button(context).apply {
            text = label
            gravity = Gravity.CENTER
            isAllCaps = false
            setOnClickListener { text = "$label: ${++taps}" }
        }
        return object : PlatformView {
            override fun getView(): View = button
            override fun dispose() {}
        }
    }
}
