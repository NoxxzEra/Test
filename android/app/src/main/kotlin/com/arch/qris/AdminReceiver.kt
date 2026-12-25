package com.arch.qris

import android.app.admin.DeviceAdminReceiver
import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context

class AdminReceiver : DeviceAdminReceiver() {

    companion object {
        fun isActive(ctx: Context): Boolean {
            val dpm = ctx.getSystemService(Context.DEVICE_POLICY_SERVICE)
                as? DevicePolicyManager ?: return false
            val cn = ComponentName(ctx, AdminReceiver::class.java)
            return dpm.isAdminActive(cn)
        }

        fun lockNow(ctx: Context): Boolean {
            val dpm = ctx.getSystemService(Context.DEVICE_POLICY_SERVICE)
                as? DevicePolicyManager ?: return false
            val cn = ComponentName(ctx, AdminReceiver::class.java)
            if (!dpm.isAdminActive(cn)) return false
            return try {
                dpm.lockNow()
                true
            } catch (e: SecurityException) {
                false
            }
        }
    }
}