package com.example.all_in_one

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject
import org.json.JSONTokener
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
        private const val flutterPrefsName = "FlutterSharedPreferences"
        private const val flutterRoutineKey = "flutter.routine_data"
        private const val widgetPrefsName = "routine_widget_cache"
        private const val widgetRoutineKey = "routine_json"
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
            if (todayItems.isEmpty()) {
                views.setViewVisibility(R.id.widget_empty, android.view.View.VISIBLE)
                views.setViewVisibility(R.id.widget_content, android.view.View.GONE)
                views.setTextViewText(R.id.widget_empty, "Aaj ke liye routine add nahi hai.")
            } else {
                views.setViewVisibility(R.id.widget_empty, android.view.View.GONE)
                views.setViewVisibility(R.id.widget_content, android.view.View.VISIBLE)
                views.setTextViewText(R.id.widget_content, todayItems.joinToString("\n"))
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
            val routineJson = getRoutineJson(context) ?: return emptyList()

            return try {
                val root = parseRoutineObject(routineJson) ?: return emptyList()
                val periodKeys = root.keys().asSequence().toList().sorted()
                val items = mutableListOf<String>()
                for (periodKey in periodKeys) {
                    val periodObject = root.optJSONObject(periodKey) ?: continue
                    val subject = findDaySubject(periodObject, todayKey)
                    if (subject.isNotEmpty() && subject != "-") {
                        items += "${periodKey.uppercase(Locale.getDefault())} • $subject"
                    }
                }
                items
            } catch (_: Exception) {
                emptyList()
            }
        }

        private fun findDaySubject(periodObject: JSONObject, todayKey: String): String {
            val direct = periodObject.optString(todayKey, "").trim()
            if (direct.isNotEmpty()) return direct

            val keys = periodObject.keys().asSequence().toList()
            for (key in keys) {
                if (key.equals(todayKey, ignoreCase = true)) {
                    return periodObject.optString(key, "").trim()
                }
            }
            return ""
        }

        private fun parseRoutineObject(rawJson: String): JSONObject? {
            val trimmed = rawJson.trim()
            if (trimmed.isEmpty()) return null

            val parsed = JSONTokener(trimmed).nextValue()
            return when (parsed) {
                is JSONObject -> parsed.optJSONObject("value") ?: parsed
                is JSONArray -> null
                is String -> {
                    val nested = parsed.trim()
                    if (nested.isEmpty()) null else JSONObject(nested)
                }
                else -> null
            }
        }

        private fun getRoutineJson(context: Context): String? {
            val widgetPrefs = context.getSharedPreferences(widgetPrefsName, Context.MODE_PRIVATE)
            val cachedJson = widgetPrefs.getString(widgetRoutineKey, null)
            if (!cachedJson.isNullOrBlank()) return cachedJson

            // Legacy fallback in case older shared_preferences backend is still in use.
            val flutterPrefs = context.getSharedPreferences(flutterPrefsName, Context.MODE_PRIVATE)
            val flutterJson = flutterPrefs.getString(flutterRoutineKey, null)
            return flutterJson?.takeIf { it.isNotBlank() }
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
