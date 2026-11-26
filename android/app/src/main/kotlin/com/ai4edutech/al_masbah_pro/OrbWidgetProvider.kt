package com.ai4edutech.al_masbah_pro

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews

/** Home-screen tasbeeh: tap the orb to count the zikr currently selected in the app. */
class OrbWidgetProvider : AppWidgetProvider() {

    companion object {
        const val ACTION_TAP = "com.ai4edutech.al_masbah_pro.ORB_TAP"
        const val ACTION_RESET = "com.ai4edutech.al_masbah_pro.ORB_RESET"
    }

    override fun onUpdate(context: Context, mgr: AppWidgetManager, ids: IntArray) {
        for (id in ids) mgr.updateAppWidget(id, build(context))
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            ACTION_TAP -> {
                val zikrId = WidgetUtils.getLong(context, "currentZikrId", 1L).toString()
                val counts = WidgetUtils.counts(context)
                val newCount = counts.optInt(zikrId, 0) + 1
                counts.put(zikrId, newCount)
                WidgetUtils.saveCounts(context, counts)
                val target = (WidgetUtils.getString(context, "w_zikr_target") ?: "33").toIntOrNull() ?: 33
                WidgetUtils.vibrate(context, if (target > 0 && newCount == target) 250L else 25L)
                refresh(context)
            }
            ACTION_RESET -> {
                val zikrId = WidgetUtils.getLong(context, "currentZikrId", 1L).toString()
                val counts = WidgetUtils.counts(context)
                counts.put(zikrId, 0)
                WidgetUtils.saveCounts(context, counts)
                WidgetUtils.vibrate(context, 40L)
                refresh(context)
            }
        }
    }

    private fun refresh(context: Context) {
        val mgr = AppWidgetManager.getInstance(context)
        val ids = mgr.getAppWidgetIds(ComponentName(context, OrbWidgetProvider::class.java))
        for (id in ids) mgr.updateAppWidget(id, build(context))
    }

    private fun build(context: Context): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_orb)
        val zikrId = WidgetUtils.getLong(context, "currentZikrId", 1L).toString()
        val count = WidgetUtils.counts(context).optInt(zikrId, 0)
        val text = WidgetUtils.getString(context, "w_zikr_text") ?: "سُبْحَانَ اللَّهِ"
        val target = (WidgetUtils.getString(context, "w_zikr_target") ?: "33").toIntOrNull() ?: 33

        views.setTextViewText(R.id.orb_zikr, WidgetUtils.shorten(text, 60))
        views.setTextViewText(R.id.orb_count, count.toString())
        if (target > 0) {
            views.setTextViewText(R.id.orb_target, if (count >= target) "✓ $target" else "/ $target")
            views.setViewVisibility(R.id.orb_progress, View.VISIBLE)
            views.setProgressBar(R.id.orb_progress, target, count.coerceAtMost(target), false)
        } else {
            views.setTextViewText(R.id.orb_target, "∞")
            views.setViewVisibility(R.id.orb_progress, View.GONE)
        }
        views.setOnClickPendingIntent(
            R.id.orb_button,
            WidgetUtils.broadcastIntent(context, OrbWidgetProvider::class.java, ACTION_TAP, 101)
        )
        views.setOnClickPendingIntent(
            R.id.orb_reset,
            WidgetUtils.broadcastIntent(context, OrbWidgetProvider::class.java, ACTION_RESET, 102)
        )
        WidgetUtils.launchAppIntent(context, 103)?.let {
            views.setOnClickPendingIntent(R.id.orb_zikr, it)
        }
        return views
    }
}
