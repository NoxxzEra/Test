package com.arch.qris

import io.flutter.plugin.common.EventChannel

object NativeEvents {
    private var sink: EventChannel.EventSink? = null

    private val handler = object : EventChannel.StreamHandler {
        override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
            sink = events
        }

        override fun onCancel(arguments: Any?) {
            sink = null
        }
    }

    val channelHandler: EventChannel.StreamHandler get() = handler

    fun emitWindow(pkg: String, cls: String) {
        val s = sink ?: return
        s.success(mapOf("type" to "window", "pkg" to pkg, "cls" to cls))
    }
}