package com.example.all_in_one

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import org.json.JSONObject
import java.util.Calendar
import java.util.Locale

class RoutineAppWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        appWidgetIds.forEach { appWidgetId ->
            updateWidget(context, appWidgetManager, appWidgetId)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            Intent.ACTION_DATE_CHANGED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            AppWidgetManager.ACTION_APPWIDGET_UPDATE,
            -> updateAll(context)
        }
    }

    companion object {
        private const val prefsName = "FlutterSharedPreferences"
        private const val routineKey = "flutter.routine_data"
        private val dayKeys = listOf(
            "monday",
            "tuesday",
            "wednesday",
            "thursday",
            "friday",
            "saturday",
            "sunday",
        )

        fun updateAll(context: Context) {
            val appWidgetManager = AppWidgetManager.getInstance(context)
            val componentName = ComponentName(context, RoutineAppWidgetProvider::class.java)
            val appWidgetIds = appWidgetManager.getAppWidgetIds(componentName)
            appWidgetIds.forEach { appWidgetId ->
                updateWidget(context, appWidgetManager, appWidgetId)
            }
        }

        private fun updateWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
        ) {
            val views = RemoteViews(context.packageName, R.layout.routine_today_widget)
            val todayKey = getTodayKey()
            val todayLabel = todayKey.replaceFirstChar { it.uppercase() }
            views.setTextViewText(R.id.widget_title, "Today's Routine - $todayLabel")

            val todayItems = getTodayItems(context, todayKey)
            val lineIds = listOf(
                R.id.widget_line_1,
                R.id.widget_line_2,
                R.id.widget_line_3,
                R.id.widget_line_4,
                R.id.widget_line_5,
                R.id.widget_line_6,
            )

            if (todayItems.isEmpty()) {
                views.setViewVisibility(R.id.widget_empty, android.view.View.VISIBLE)
                views.setTextViewText(R.id.widget_empty, "Aaj ke liye routine add nahi hai.")
            } else {
                views.setViewVisibility(R.id.widget_empty, android.view.View.GONE)
            }

            lineIds.forEachIndexed { index, lineId ->
                if (index < todayItems.size) {
                    views.setViewVisibility(lineId, android.view.View.VISIBLE)
                    views.setTextViewText(lineId, todayItems[index])
                } else {
                    views.setViewVisibility(lineId, android.view.View.GONE)
                    views.setTextViewText(lineId, "")
                }
            }

            val launchIntent = Intent(context, MainActivity::class.java)
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        private fun getTodayItems(context: Context, todayKey: String): List<String> {
            val prefs = context.getSharedPreferences(prefsName, Context.MODE_PRIVATE)
            val routineJson = prefs.getString(routineKey, null) ?: return emptyList()

            return try {
                val root = JSONObject(routineJson)
                val periodKeys = root.keys().asSequence().toList().sorted()
                val items = mutableListOf<String>()
                for (periodKey in periodKeys) {
                    val periodObject = root.optJSONObject(periodKey) ?: continue
                    val subject = periodObject.optString(todayKey, "").trim()
                    if (subject.isNotEmpty() && subject != "-") {
                        items += "${periodKey.uppercase(Locale.getDefault())} • $subject"
                    }
                }
                items
            } catch (_: Exception) {
                emptyList()
            }
        }

        private fun getTodayKey(): String {
            val dayOfWeek = Calendar.getInstance().get(Calendar.DAY_OF_WEEK)
            val index = when (dayOfWeek) {
                Calendar.MONDAY -> 0
                Calendar.TUESDAY -> 1
                Calendar.WEDNESDAY -> 2
                Calendar.THURSDAY -> 3
                Calendar.FRIDAY -> 4
                Calendar.SATURDAY -> 5
                Calendar.SUNDAY -> 6
                else -> 0
            }
            return dayKeys[index]
        }
    }
}
