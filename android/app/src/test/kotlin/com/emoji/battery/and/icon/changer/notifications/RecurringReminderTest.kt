package com.emoji.battery.and.icon.changer.notifications

import android.app.AlarmManager
import android.app.Application
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import org.junit.Assert.*
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.time.Duration

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [28], manifest = Config.NONE, application = Application::class)
class RecurringReminderTest {
    private lateinit var context: Context
    private var now = 1800000000000L
    private val copy = mapOf("enabled" to true, "title" to "Cute battery", "body" to "Explore styles",
        "button" to "Explore", "channel" to "Style reminder", "description" to "Battery styles")
    private fun alarms() = shadowOf(context.getSystemService(AlarmManager::class.java)).scheduledAlarms
    private fun notifications() = shadowOf(context.getSystemService(NotificationManager::class.java))

    @Before fun setup() {
        context = RuntimeEnvironment.getApplication()
        context.getSharedPreferences("recurring_style_reminder", Context.MODE_PRIVATE).edit().clear().commit()
        RecurringReminder.foreground = false
        now = 1800000000000L
        RecurringReminder.clock = { now }
    }

    @Test fun foregroundConfigWaitsForDepartureAndRepeatedStopsDoNotResetTheAlarm() {
        RecurringReminder.resumed(context)
        RecurringReminder.configure(context, copy)
        assertEquals(0L, RecurringReminder.dueAt(context))
        assertTrue(alarms().isEmpty())
        val startedAt = now
        RecurringReminder.stopped(context)
        val due = RecurringReminder.dueAt(context)
        assertTrue(due in (startedAt + RecurringReminder.MIN_DELAY)..(startedAt + RecurringReminder.MAX_DELAY))
        RecurringReminder.stopped(context)
        assertEquals(due, RecurringReminder.dueAt(context))
        assertEquals(1, alarms().size)
    }

    @Test fun receiverContinuesForManyDaysWithoutAnyActivityOrFlutterLaunch() {
        RecurringReminder.configure(context, copy)
        repeat(35) {
            val old = RecurringReminder.dueAt(context)
            now += Duration.ofDays(1).toMillis()
            val startedAt = now
            RecurringReminder.fire(context, old)
            val next = RecurringReminder.dueAt(context)
            assertTrue(next in (startedAt + RecurringReminder.MIN_DELAY)..(startedAt + RecurringReminder.MAX_DELAY))
            assertEquals(1, alarms().size)
            val posted = notifications().getNotification(RecurringReminder.ID)
            assertNotNull(posted)
            assertEquals(RecurringReminder.ACTION_OPEN, shadowOf(posted.contentIntent).savedIntent.action)
        }
    }

    @Test fun returnCancelsAndStaleReceiverCannotNotifyAfterReturn() {
        RecurringReminder.configure(context, copy)
        val stale = RecurringReminder.dueAt(context)
        RecurringReminder.resumed(context)
        assertEquals(0L, RecurringReminder.dueAt(context))
        assertTrue(alarms().isEmpty())
        now += Duration.ofDays(1).toMillis()
        RecurringReminder.fire(context, stale)
        assertNull(notifications().getNotification(RecurringReminder.ID))
        RecurringReminder.stopped(context)
        assertTrue(RecurringReminder.dueAt(context) > now)
    }

    @Test fun bootRestoresExistingDeadlineWithoutDuplicateAlarmsAndOverdueBootDoesNotBurst() {
        RecurringReminder.configure(context, copy)
        val due = RecurringReminder.dueAt(context)
        RecurringReminderReceiver().onReceive(context, Intent(Intent.ACTION_BOOT_COMPLETED))
        assertEquals(due, RecurringReminder.dueAt(context))
        assertEquals(1, alarms().size)
        now += Duration.ofDays(2).toMillis()
        RecurringReminderReceiver().onReceive(context, Intent(Intent.ACTION_MY_PACKAGE_REPLACED))
        assertEquals(now + 1000, RecurringReminder.dueAt(context))
        assertEquals(1, alarms().size)
        assertNull(notifications().getNotification(RecurringReminder.ID))
    }

    @Test fun disabledNotificationsCancelAnExistingChainAndNeverPost() {
        RecurringReminder.configure(context, copy)
        val stale = RecurringReminder.dueAt(context)
        RecurringReminder.configure(context, copy + ("enabled" to false))
        RecurringReminder.stopped(context)
        now += Duration.ofDays(1).toMillis()
        RecurringReminder.fire(context, stale)
        assertEquals(0L, RecurringReminder.dueAt(context))
        assertTrue(alarms().isEmpty())
        assertNull(notifications().getNotification(RecurringReminder.ID))
    }

    @Test fun staleAlarmCannotReplaceANewerInactivityCountdown() {
        RecurringReminder.configure(context, copy)
        val stale = RecurringReminder.dueAt(context)
        RecurringReminder.resumed(context)
        now += Duration.ofHours(5).toMillis()
        RecurringReminder.stopped(context)
        val current = RecurringReminder.dueAt(context)
        RecurringReminder.fire(context, stale)
        assertEquals(current, RecurringReminder.dueAt(context))
        assertEquals(1, alarms().size)
        assertNull(notifications().getNotification(RecurringReminder.ID))
    }
}
