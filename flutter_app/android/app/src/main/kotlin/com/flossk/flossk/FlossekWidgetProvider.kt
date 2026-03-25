package com.flossk.flossk

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews

class FlossekWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs: SharedPreferences = context.getSharedPreferences(
                "HomeWidgetPreferences", Context.MODE_PRIVATE
            )

            val remaining = prefs.getString("remaining", "0") ?: "0"
            val income = prefs.getString("total_income", "0") ?: "0"
            val expenses = prefs.getString("total_expenses", "0") ?: "0"
            val currency = prefs.getString("currency", "ع.د") ?: "ع.د"
            val lastUpdated = prefs.getString("last_updated", "--:--") ?: "--:--"

            val views = RemoteViews(context.packageName, R.layout.flossk_widget)
            views.setTextViewText(R.id.tv_remaining, remaining)
            views.setTextViewText(R.id.tv_income, income)
            views.setTextViewText(R.id.tv_expenses, expenses)
            views.setTextViewText(R.id.tv_currency, currency)
            views.setTextViewText(R.id.tv_last_updated, lastUpdated)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
