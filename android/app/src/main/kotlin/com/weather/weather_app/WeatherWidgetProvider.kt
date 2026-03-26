package com.weather.weather_app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import es.antonborri.home_widget.HomeWidgetLaunchIntent

class WeatherWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.widget_layout).apply {
                val pendingIntent = HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)
                setOnClickPendingIntent(R.id.widget_root, pendingIntent)

                val location = widgetData.getString("location_name", "Unknown Location")
                val temperature = widgetData.getString("temperature", "--°")
                val condition = widgetData.getString("condition", "Current Weather")

                setTextViewText(R.id.location_text, location)
                setTextViewText(R.id.temperature_text, temperature)
                setTextViewText(R.id.condition_text, condition)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
