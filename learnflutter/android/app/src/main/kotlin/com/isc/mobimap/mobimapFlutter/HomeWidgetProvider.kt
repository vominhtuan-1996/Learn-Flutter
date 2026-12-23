package com.isc.mobimap.mobimapFlutter

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import com.isc.mobimap.mobimapFlutter.R
import org.json.JSONArray

class AppHomeWidgetProvider : es.antonborri.home_widget.HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.home_widget)

            val userName    = widgetData.getString("user_name",    "—") ?: "—"
            val balance     = widgetData.getString("balance",      "—") ?: "—"
            val lastUpdated = widgetData.getString("last_updated", "—") ?: "—"
            val statsJson   = widgetData.getString("stats", null)

            val stats: List<Pair<String, String>> = runCatching {
                val arr = JSONArray(statsJson ?: "[]")
                (0 until minOf(arr.length(), 4)).map { i ->
                    val obj = arr.getJSONObject(i)
                    Pair(obj.optString("label", "—"), obj.optString("value", "—"))
                }
            }.getOrDefault(emptyList())

            views.setTextViewText(R.id.widget_avatar, userName.firstOrNull()?.toString() ?: "A")
            views.setTextViewText(R.id.widget_user_name, userName)
            views.setTextViewText(R.id.widget_balance, balance)
            views.setTextViewText(R.id.widget_last_updated, "Cập nhật: $lastUpdated")

            val statSlots = listOf(
                Pair(R.id.widget_stat0_value, R.id.widget_stat0_label),
                Pair(R.id.widget_stat1_value, R.id.widget_stat1_label),
                Pair(R.id.widget_stat2_value, R.id.widget_stat2_label),
                Pair(R.id.widget_stat3_value, R.id.widget_stat3_label),
            )
            statSlots.forEachIndexed { i, (vId, lId) ->
                val stat = stats.getOrNull(i)
                views.setTextViewText(vId, stat?.second ?: "—")
                views.setTextViewText(lId, stat?.first ?: "—")
            }

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
