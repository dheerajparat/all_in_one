package com.example.all_in_one

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "routine_widget_channel"
    private val widgetPrefsName = "routine_widget_cache"
    private val widgetRoutineKey = "routine_json"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "refreshRoutineWidget" -> {
                    val routineJson = call.argument<String>("routineJson")
                    if (!routineJson.isNullOrBlank()) {
                        getSharedPreferences(widgetPrefsName, MODE_PRIVATE)
                            .edit()
                            .putString(widgetRoutineKey, routineJson)
                            .apply()
                    }
                    RoutineAppWidgetProvider.updateAll(this)
                    forceLauncherRefresh()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun forceLauncherRefresh() {
        val appWidgetManager = AppWidgetManager.getInstance(this)
        val componentName = ComponentName(this, RoutineAppWidgetProvider::class.java)
        val appWidgetIds = appWidgetManager.getAppWidgetIds(componentName)
        if (appWidgetIds.isEmpty()) return

        val updateIntent = Intent(this, RoutineAppWidgetProvider::class.java).apply {
            action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, appWidgetIds)
        }
        sendBroadcast(updateIntent)
    }
}
