package com.example.game

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class AscensionFocusWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (appWidgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        const val PREFS_NAME = "ascension_widget_prefs"
        const val KEY_ATTENTION_PERCENT = "attention_percent"
        const val KEY_ATTENTION_ZONE = "attention_zone"
        const val KEY_DAILY_RANK = "daily_rank"
        const val EXTRA_WIDGET_ACTION = "ascension_widget_action"
        const val ACTION_SPEND = "spend"
        const val ACTION_RECOVER = "recover"

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, AscensionFocusWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            for (id in ids) {
                updateWidget(context, manager, id)
            }
        }

        private fun updateWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val attention = prefs.getInt(KEY_ATTENTION_PERCENT, 100).coerceIn(0, 100)
            val zone = prefs.getString(KEY_ATTENTION_ZONE, "Deep Focus") ?: "Deep Focus"
            val rank = prefs.getString(KEY_DAILY_RANK, "Black Iron") ?: "Black Iron"

            val views = RemoteViews(context.packageName, R.layout.ascension_focus_widget)
            views.setProgressBar(R.id.widget_attention_bar, 100, attention, false)
            views.setTextViewText(R.id.widget_attention_percent, "$attention%")
            views.setTextViewText(R.id.widget_attention_zone, zone)
            views.setTextViewText(R.id.widget_rank, rank)

            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            val openPending = PendingIntent.getActivity(
                context,
                100,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_root, openPending)

            val spendIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra(EXTRA_WIDGET_ACTION, ACTION_SPEND)
            }
            val spendPending = PendingIntent.getActivity(
                context,
                101,
                spendIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_btn_spend, spendPending)

            val recoverIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra(EXTRA_WIDGET_ACTION, ACTION_RECOVER)
            }
            val recoverPending = PendingIntent.getActivity(
                context,
                102,
                recoverIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_btn_recover, recoverPending)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
