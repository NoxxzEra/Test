package com.arch.qris

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
import android.content.Intent
import android.graphics.Path
import android.graphics.Rect
import android.os.Bundle
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

class ArchAccessibilityService : AccessibilityService() {

    companion object {
        @Volatile
        private var instance: ArchAccessibilityService? = null
        fun get(): ArchAccessibilityService? = instance
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        val pkg = event.packageName?.toString() ?: return
        if (pkg == "id.dana") {
            val cls = event.className?.toString() ?: "unknown"
            NativeEvents.emitWindow(pkg, cls)
        }
    }

    override fun onInterrupt() {}

    override fun onUnbind(intent: Intent?): Boolean {
        if (instance === this) instance = null
        return super.onUnbind(intent)
    }

    fun tap(x: Float, y: Float) {
        val path = Path()
        path.moveTo(x, y)
        val stroke = GestureDescription.StrokeDescription(path, 0, 50)
        val builder = GestureDescription.Builder()
        builder.addStroke(stroke)
        dispatchGesture(builder.build(), null, null)
    }

    fun tapNodeByText(text: String): Boolean {
        val root = rootInActiveWindow ?: return false
        val nodes = root.findAccessibilityNodeInfosByText(text) ?: return false
        for (n in nodes) {
            if (n.isClickable) return n.performAction(AccessibilityNodeInfo.ACTION_CLICK)
            var p = n.parent
            while (p != null) {
                if (p.isClickable) return p.performAction(AccessibilityNodeInfo.ACTION_CLICK)
                p = p.parent
            }
        }
        return false
    }

    fun tapNodeById(viewId: String): Boolean {
        val root = rootInActiveWindow ?: return false
        val nodes = root.findAccessibilityNodeInfosByViewId(viewId) ?: return false
        for (n in nodes) {
            if (n.isClickable) return n.performAction(AccessibilityNodeInfo.ACTION_CLICK)
            var p = n.parent
            while (p != null) {
                if (p.isClickable) return p.performAction(AccessibilityNodeInfo.ACTION_CLICK)
                p = p.parent
            }
        }
        return false
    }

    fun setTextById(viewId: String, value: String): Boolean {
        val root = rootInActiveWindow ?: return false
        val nodes = root.findAccessibilityNodeInfosByViewId(viewId) ?: return false
        for (n in nodes) {
            n.performAction(AccessibilityNodeInfo.ACTION_FOCUS)
            val args = Bundle()
            args.putCharSequence(
                AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE, value
            )
            if (n.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, args)) return true
        }
        return false
    }

    fun dumpScreen(): String {
        val root = rootInActiveWindow ?: return "root=null"
        val sb = StringBuilder()
        dumpNode(root, sb, 0)
        return sb.toString()
    }

    private fun dumpNode(n: AccessibilityNodeInfo?, sb: StringBuilder, depth: Int) {
        if (n == null) return
        for (i in 0 until depth) sb.append("  ")
        val rect = Rect()
        n.getBoundsInScreen(rect)
        sb.append(n.className ?: "?")
            .append(" id=").append(n.viewIdResourceName)
            .append(" text=").append(n.text)
            .append(" desc=").append(n.contentDescription)
            .append(" clickable=").append(n.isClickable)
            .append(" bounds=").append(rect.toShortString())
            .append("\n")
        for (i in 0 until n.childCount) {
            dumpNode(n.getChild(i), sb, depth + 1)
        }
    }

    fun getForegroundPackage(): String {
        val root = rootInActiveWindow ?: return ""
        return root.packageName?.toString() ?: ""
    }
}