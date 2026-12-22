package com.apps.winka.brainvolve

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.util.AtomicFile
import android.util.Log
import java.io.File
import java.io.FileNotFoundException
import java.util.Calendar
import org.json.JSONObject

internal class TrainingReminder(private val context: Context) {
    private data class Schedule(val minutes: Int, val message: String, val due: Long)

    private val file = AtomicFile(File(context.noBackupFilesDir, "training-reminder.json"))
    private val alarms = context.getSystemService(AlarmManager::class.java)
    private val notifications = context.getSystemService(NotificationManager::class.java)

    fun needsPermission(): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED

    private fun allowed(): Boolean {
        if (needsPermission() || !notifications.areNotificationsEnabled()) return false
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
            notifications.getNotificationChannel(CHANNEL)?.importance != NotificationManager.IMPORTANCE_NONE
    }

    fun state(): Map<String, Any?> = mapOf("allowed" to allowed(), "minutes" to read()?.minutes)

    fun schedule(minutes: Int, message: String): Map<String, Any?> {
        if (allowed()) {
            createChannel()
            val previous = read()
            val next = Schedule(minutes, message, nextDue(System.currentTimeMillis(), minutes))
            write(next)
            try {
                arm(next.due)
            } catch (error: Exception) {
                write(previous)
                throw error
            }
        }
        return state()
    }

    fun cancel(): Map<String, Any?> {
        write(null)
        alarmIntent(0, PendingIntent.FLAG_NO_CREATE)?.let {
            alarms.cancel(it)
            it.cancel()
        }
        notifications.cancel(NOTIFICATION_ID)
        return state()
    }

    fun restore(recalculate: Boolean = false) {
        val saved = read() ?: return
        val now = System.currentTimeMillis()
        val needsNewDate = recalculate || !sameDay(saved.due, now) && saved.due < now
        val schedule = if (needsNewDate) {
            saved.copy(due = nextDue(now, saved.minutes)).also(::write)
        } else {
            saved
        }
        arm(schedule.due)
    }

    fun deliver(due: Long) {
        val saved = read() ?: return
        val now = System.currentTimeMillis()
        if (saved.due != due || now < due) return
        val next = saved.copy(due = nextDue(now, saved.minutes))
        write(next)
        arm(next.due)
        if (!sameDay(due, now) || !allowed()) return
        createChannel()
        val launch = Intent(context, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        val content = PendingIntent.getActivity(
            context, NOTIFICATION_ID, launch, PendingIntent.FLAG_IMMUTABLE,
        )
        @Suppress("DEPRECATION")
        val notification = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL)
        } else {
            Notification.Builder(context).setDefaults(Notification.DEFAULT_SOUND)
        }
        notifications.notify(
            NOTIFICATION_ID,
            notification
                .setSmallIcon(R.drawable.ic_training_reminder)
                .setContentTitle(context.getString(R.string.training_reminder_app))
                .setContentText(saved.message)
                .setStyle(Notification.BigTextStyle().bigText(saved.message))
                .setContentIntent(content)
                .setAutoCancel(true)
                .setVisibility(Notification.VISIBILITY_PRIVATE)
                .build(),
        )
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            notifications.createNotificationChannel(
                NotificationChannel(
                    CHANNEL, context.getString(R.string.training_reminder_channel),
                    NotificationManager.IMPORTANCE_DEFAULT,
                ),
            )
        }
    }

    private fun arm(due: Long) {
        val intent = checkNotNull(alarmIntent(due, PendingIntent.FLAG_UPDATE_CURRENT))
        alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, due, intent)
    }

    private fun alarmIntent(due: Long, flag: Int): PendingIntent? = PendingIntent.getBroadcast(
        context,
        NOTIFICATION_ID,
        Intent(context, TrainingReminderReceiver::class.java)
            .setAction(DELIVER)
            .putExtra(EXTRA_DUE, due),
        flag or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun read(): Schedule? {
        val bytes = try {
            file.readFully()
        } catch (_: FileNotFoundException) {
            if (file.baseFile.exists()) error("Could not read reminder")
            return null
        }
        val json = JSONObject(bytes.toString(Charsets.UTF_8))
        if (!json.has("minutes")) return null
        val minutes = json.getInt("minutes")
        val message = json.getString("message")
        val due = json.getLong("due")
        check(minutes in 0..1439 && message.isNotBlank() && due > 0)
        return Schedule(minutes, message, due)
    }

    private fun write(schedule: Schedule?) {
        val json = JSONObject()
        if (schedule != null) {
            json.put("minutes", schedule.minutes).put("message", schedule.message).put("due", schedule.due)
        }
        val stream = file.startWrite()
        try {
            stream.write(json.toString().toByteArray(Charsets.UTF_8))
            file.finishWrite(stream)
        } catch (error: Exception) {
            file.failWrite(stream)
            throw error
        }
    }

    private fun nextDue(now: Long, minutes: Int): Long {
        val today = Calendar.getInstance().apply { timeInMillis = now }
        fun atTime(): Long = Calendar.getInstance().apply {
            clear()
            set(today.get(Calendar.YEAR), today.get(Calendar.MONTH), today.get(Calendar.DAY_OF_MONTH),
                minutes / 60, minutes % 60, 0)
        }.timeInMillis
        val candidate = atTime()
        if (candidate > now) return candidate
        today.add(Calendar.DAY_OF_MONTH, 1)
        return atTime()
    }

    private fun sameDay(first: Long, second: Long): Boolean {
        val a = Calendar.getInstance().apply { timeInMillis = first }
        val b = Calendar.getInstance().apply { timeInMillis = second }
        return a.get(Calendar.YEAR) == b.get(Calendar.YEAR) &&
            a.get(Calendar.DAY_OF_YEAR) == b.get(Calendar.DAY_OF_YEAR)
    }

    companion object {
        private const val CHANNEL = "training_reminders"
        private const val NOTIFICATION_ID = 421
        internal const val DELIVER = "com.apps.winka.brainvolve.TRAINING_REMINDER"
        internal const val EXTRA_DUE = "due"
    }
}

class TrainingReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val reminder = TrainingReminder(context)
        try {
            when (intent.action) {
                TrainingReminder.DELIVER -> reminder.deliver(intent.getLongExtra(TrainingReminder.EXTRA_DUE, 0))
                Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED -> reminder.restore()
                Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED -> reminder.restore(recalculate = true)
            }
        } catch (error: Exception) {
            Log.w("CogniviaReminder", "Could not update the training reminder", error)
        }
    }
}
