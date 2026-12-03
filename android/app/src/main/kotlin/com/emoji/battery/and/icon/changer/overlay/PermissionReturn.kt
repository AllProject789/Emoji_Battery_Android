package com.emoji.battery.and.icon.changer.overlay

import android.content.Context
import android.content.Intent
import com.emoji.battery.and.icon.changer.MainActivity

/** One-shot handoff for an enable flow explicitly started from our app. */
object PermissionReturn {
    private const val PREFS = "accessibility_handoff"
    private const val DEADLINE = "return_deadline"
    private const val WINDOW_MS = 5 * 60 * 1000L

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun arm(context: Context) {
        prefs(context).edit().putLong(DEADLINE, System.currentTimeMillis() + WINDOW_MS).apply()
    }

    fun cancel(context: Context) {
        prefs(context).edit().remove(DEADLINE).apply()
    }

    fun onServiceConnected(context: Context) {
        val deadline = prefs(context).getLong(DEADLINE, 0L)
        cancel(context)
        val remaining = deadline - System.currentTimeMillis()
        // Never reopen the app on a routine reconnect, reboot, or an old/cancelled request.
        if (remaining !in 1..WINDOW_MS) return
        runCatching {
            context.startActivity(Intent(context, MainActivity::class.java).addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP,
            ))
        }.onFailure { android.util.Log.w("BatteryPermission", "Could not return from Accessibility settings", it) }
    }
}
