package com.arch.qris

import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val methodChannel = "arch.qris/native"
    private val eventChannel = "arch.qris/events"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        NativeBridge.attach(applicationContext)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, eventChannel)
            .setStreamHandler(NativeEvents.channelHandler)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, methodChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startService" -> {
                        NativeBridge.ensureOverlayService(applicationContext)
                        result.success(true)
                    }
                    "showOverlay" -> {
                        NativeBridge.startOverlay(applicationContext, "show")
                        result.success(true)
                    }
                    "hideOverlay" -> {
                        NativeBridge.startOverlay(applicationContext, "hide")
                        result.success(true)
                    }
                    "lockNow" -> {
                        result.success(AdminReceiver.lockNow(applicationContext))
                    }
                    "isAdmin" -> {
                        result.success(AdminReceiver.isActive(applicationContext))
                    }
                    "isAccessibilityEnabled" -> {
                        result.success(NativeBridge.isAccessibilityEnabled(applicationContext))
                    }
                    "openAccessibilitySettings" -> {
                        NativeBridge.openAccessibilitySettings(applicationContext)
                        result.success(true)
                    }
                    "openOverlaySettings" -> {
                        NativeBridge.openOverlaySettings(applicationContext)
                        result.success(true)
                    }
                    "openAdminSettings" -> {
                        NativeBridge.openAdminSettings(applicationContext)
                        result.success(true)
                    }
                    "tap" -> {
                        val x = call.argument<Double>("x")?.toFloat() ?: 0f
                        val y = call.argument<Double>("y")?.toFloat() ?: 0f
                        ArchAccessibilityService.get()?.tap(x, y)
                        result.success(true)
                    }
                    "click" -> {
                        val text = call.argument<String>("text") ?: ""
                        val ok = ArchAccessibilityService.get()?.tapNodeByText(text) ?: false
                        result.success(ok)
                    }
                    "clickId" -> {
                        val id = call.argument<String>("id") ?: ""
                        val ok = ArchAccessibilityService.get()?.tapNodeById(id) ?: false
                        result.success(ok)
                    }
                    "setText" -> {
                        val id = call.argument<String>("id") ?: ""
                        val value = call.argument<String>("value") ?: ""
                        val ok = ArchAccessibilityService.get()?.setTextById(id, value) ?: false
                        result.success(ok)
                    }
                    "dumpScreen" -> {
                        val dump = ArchAccessibilityService.get()?.dumpScreen() ?: "off"
                        result.success(dump)
                    }
                    "foregroundPackage" -> {
                        val p = ArchAccessibilityService.get()?.getForegroundPackage() ?: ""
                        result.success(p)
                    }
                    "openPackage" -> {
                        val pkg = call.argument<String>("pkg") ?: ""
                        val ok = NativeBridge.openPackage(applicationContext, pkg)
                        result.success(ok)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        NativeBridge.ensureOverlayService(applicationContext)
    }
}