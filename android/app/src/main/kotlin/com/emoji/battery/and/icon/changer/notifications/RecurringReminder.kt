package com.emoji.battery.and.icon.changer.notifications

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.graphics.drawable.Icon
import android.util.Log
import com.emoji.battery.and.icon.changer.MainActivity
import com.emoji.battery.and.icon.changer.R
import com.google.firebase.FirebaseApp
import com.google.firebase.analytics.FirebaseAnalytics
import kotlin.random.Random

/** A single persistent alarm: every delivery arms the next without starting Flutter. */
object RecurringReminder {
    const val ID = 2401
    const val ACTION_OPEN = "com.emoji.battery.and.icon.changer.action.REMINDER"
    const val ACTION_FIRE = "com.emoji.battery.and.icon.changer.action.RECURRING_REMINDER"
    const val MIN_DELAY = 21L * 60 * 60 * 1000
    const val MAX_DELAY = 24L * 60 * 60 * 1000
    private const val CHANNEL = "recurring_style_reminder"
    private const val STORE = "recurring_style_reminder"
    @Volatile internal var foreground = false
    internal var clock: () -> Long = { System.currentTimeMillis() }

    private fun prefs(context: Context) = context.getSharedPreferences(STORE, Context.MODE_PRIVATE)
    fun nextDue(now: Long) = now + Random.nextLong(MIN_DELAY, MAX_DELAY + 1)
    fun dueAt(context: Context) = prefs(context).getLong("due", 0)

    fun configure(context: Context, values: Map<*, *>): Long {
        val enabled = values["enabled"] == true
        prefs(context).edit().putBoolean("enabled", enabled)
            .putString("title", values["title"] as? String ?: "")
            .putString("body", values["body"] as? String ?: "")
            .putString("button", values["button"] as? String ?: "")
            .putString("channel", values["channel"] as? String ?: "")
            .putString("description", values["description"] as? String ?: "").commit()
        if (!enabled || foreground) cancel(context)
        else if (dueAt(context) == 0L) arm(context, nextDue(clock()))
        return dueAt(context)
    }

    fun resumed(context: Context) {
        foreground = true
        cancel(context)
        manager(context).cancel(ID)
    }

    fun stopped(context: Context) {
        foreground = false
        if (allowed(context) && dueAt(context) == 0L) arm(context, nextDue(clock()))
    }

    fun restore(context: Context) {
        if (foreground || !allowed(context)) return
        val due = dueAt(context)
        // One overdue notification after boot, never a catch-up burst.
        arm(context, if (due == 0L) nextDue(clock()) else maxOf(due, clock() + 1000))
    }

    fun fire(context: Context, expectedDue: Long) {
        val due = dueAt(context)
        if (due == 0L || expectedDue != due) return // stale/cancelled broadcast
        if (foreground || !allowed(context)) {
            cancel(context)
            return
        }
        if (clock() < due) {
            arm(context, due) // wall clock moved backwards
            return
        }
        // Persist/arm first: even a rendering failure cannot stop later reminders.
        arm(context, nextDue(clock()))
        runCatching { post(context) }.onFailure { failed(context, it) }
    }

    private fun manager(context: Context) = context.getSystemService(NotificationManager::class.java)
    private fun allowed(context: Context): Boolean {
        if (!prefs(context).getBoolean("enabled", false) || !manager(context).areNotificationsEnabled()) return false
        return manager(context).getNotificationChannel(CHANNEL)?.importance != NotificationManager.IMPORTANCE_NONE
    }

    private fun operation(context: Context, due: Long) = PendingIntent.getBroadcast(
        context, ID, Intent(context, RecurringReminderReceiver::class.java)
            .setAction(ACTION_FIRE).putExtra("due", due),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun arm(context: Context, due: Long) {
        runCatching {
            context.getSystemService(AlarmManager::class.java)
                .setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, due, operation(context, due))
            prefs(context).edit().putLong("due", due).commit()
            event(context, "BT_NOTIF_REPEAT_SCHEDULED")
            Log.i("RecurringReminder", "scheduled due=$due delayMs=${due - clock()}")
        }.onFailure {
            prefs(context).edit().remove("due").commit()
            failed(context, it)
        }
    }

    private fun cancel(context: Context) {
        val hadAlarm = dueAt(context) != 0L
        runCatching { context.getSystemService(AlarmManager::class.java).cancel(operation(context, 0)) }
        prefs(context).edit().remove("due").commit()
        if (hadAlarm) event(context, "BT_NOTIF_REPEAT_CANCELLED")
    }

    private fun post(context: Context) {
        val p = prefs(context)
        val m = manager(context)
        m.createNotificationChannel(NotificationChannel(CHANNEL, p.getString("channel", "") ?: "Style reminder", NotificationManager.IMPORTANCE_HIGH)
            .apply { description = p.getString("description", "") })
        if (m.getNotificationChannel(CHANNEL)?.importance == NotificationManager.IMPORTANCE_NONE) return
        val tap = PendingIntent.getActivity(context, ID,
            Intent(context, MainActivity::class.java).setAction(ACTION_OPEN)
                .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val art = runCatching { BitmapFactory.decodeResource(context.resources, R.drawable.ic_launcher_fg) }.getOrNull()
        val notification = Notification.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_notify).setLargeIcon(art)
            .setContentTitle(p.getString("title", "")).setContentText(p.getString("body", ""))
            .setStyle(Notification.BigTextStyle().bigText(p.getString("body", "")))
            .setContentIntent(tap).setAutoCancel(true)
            .addAction(Notification.Action.Builder(null as Icon?, p.getString("button", ""), tap).build())
            .build()
        m.notify(ID, notification)
        event(context, "BT_NOTIF_REPEAT_POSTED") // OS post, not proof the user saw it
        Log.i("RecurringReminder", "posted id=$ID; nextDue=${dueAt(context)}")
    }

    private fun failed(context: Context, error: Throwable) {
        Log.w("RecurringReminder", "failed", error)
        event(context, "BT_NOTIF_REPEAT_FAILED")
    }

    private fun event(context: Context, name: String) {
        Log.i("RecurringReminder", name)
        runCatching {
            val debug = context.applicationInfo.flags and android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE != 0
            if (!debug && FirebaseApp.getApps(context).isNotEmpty()) FirebaseAnalytics.getInstance(context).logEvent(name, null)
        }
    }
}

class RecurringReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        runCatching {
            when (intent.action) {
                RecurringReminder.ACTION_FIRE -> RecurringReminder.fire(context, intent.getLongExtra("due", 0))
                Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED -> RecurringReminder.restore(context)
            }
        }.onFailure { Log.w("RecurringReminder", "receiver failed", it) }
    }
}
