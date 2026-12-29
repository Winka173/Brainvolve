package com.apps.winka.brainvolve

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/** Home-screen widget: the streak and today's training, tap to open the app. */
class CogniviaWidgetProvider : HomeWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            ACTION_NEW_DAY, Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED -> {
                val manager = AppWidgetManager.getInstance(context)
                val ids = manager.getAppWidgetIds(
                    ComponentName(context, CogniviaWidgetProvider::class.java),
                )
                if (ids.isNotEmpty()) {
                    onUpdate(context, manager, ids, HomeWidgetPlugin.getData(context))
                }
            }
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val date = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        // The app stores what each line becomes once its last valid day is over,
        // so a new day shows without opening the app.
        fun line(key: String): String? {
            val until = widgetData.getString("${key}_until", null)
            val expired = until != null && date > until
            return widgetData.getString(if (expired) "${key}_zero" else key, null)
        }
        val streak = line("streak") ?: context.getString(R.string.training_reminder_app)
        val today = line("today")
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.cognivia_widget).apply {
                setTextViewText(R.id.widget_streak, streak)
                setTextViewText(R.id.widget_today, today.orEmpty())
                setViewVisibility(
                    R.id.widget_today,
                    if (today.isNullOrEmpty()) View.GONE else View.VISIBLE,
                )
                setOnClickPendingIntent(
                    R.id.widget_root,
                    HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
                )
            }
            appWidgetManager.updateAppWidget(id, views)
        }
        if (appWidgetIds.isNotEmpty()) scheduleNewDay(context)
    }

    override fun onDisabled(context: Context) {
        context.getSystemService(AlarmManager::class.java).cancel(newDayIntent(context))
        super.onDisabled(context)
    }

    /** Redraws just after midnight, or when the phone next wakes up. */
    private fun scheduleNewDay(context: Context) {
        val midnight = Calendar.getInstance().apply {
            add(Calendar.DAY_OF_YEAR, 1)
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 1)
            set(Calendar.MILLISECOND, 0)
        }
        context.getSystemService(AlarmManager::class.java).setWindow(
            AlarmManager.RTC,
            midnight.timeInMillis,
            NEW_DAY_WINDOW_MS,
            newDayIntent(context),
        )
    }

    private fun newDayIntent(context: Context): PendingIntent = PendingIntent.getBroadcast(
        context,
        0,
        Intent(context, CogniviaWidgetProvider::class.java).setAction(ACTION_NEW_DAY),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private companion object {
        const val ACTION_NEW_DAY = "com.apps.winka.brainvolve.widget.NEW_DAY"
        const val NEW_DAY_WINDOW_MS = 10 * 60 * 1000L
    }
}
