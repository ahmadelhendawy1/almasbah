package com.ai4edutech.al_masbah_pro

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/** Home-screen reminder: rotating ayah / hadith that encourages zikr. Tap for the next one. */
class ReminderWidgetProvider : AppWidgetProvider() {

    companion object {
        const val ACTION_NEXT = "com.ai4edutech.al_masbah_pro.REMINDER_NEXT"
        private val FALLBACK = arrayOf(
            "﴿أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ﴾\nسورة الرعد ٢٨",
            "«مَنْ صَلَّى عَلَيَّ صَلَاةً وَاحِدَةً صَلَّى اللَّهُ عَلَيْهِ بِهَا عَشْرًا»\nرواه مسلم"
        )
    }

    override fun onUpdate(context: Context, mgr: AppWidgetManager, ids: IntArray) {
        // periodic update (every ~30 min) rotates the text
        advance(context)
        for (id in ids) mgr.updateAppWidget(id, build(context))
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_NEXT) {
            advance(context)
            val mgr = AppWidgetManager.getInstance(context)
            val ids = mgr.getAppWidgetIds(ComponentName(context, ReminderWidgetProvider::class.java))
            for (id in ids) mgr.updateAppWidget(id, build(context))
        }
    }

    private fun advance(context: Context) {
        val st = WidgetUtils.widgetState(context)
        st.edit().putInt("tip_index", st.getInt("tip_index", 0) + 1).apply()
    }

    private fun build(context: Context): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_reminder)
        val tips = WidgetUtils.tips(context)
        val count = if (tips.length() > 0) tips.length() else FALLBACK.size
        val idx = Math.floorMod(WidgetUtils.widgetState(context).getInt("tip_index", 0), count)
        val tip = if (tips.length() > 0) tips.optString(idx, FALLBACK[0]) else FALLBACK[idx]
        val parts = tip.split("\n", limit = 2)
        views.setTextViewText(R.id.r_text, parts[0])
        views.setTextViewText(R.id.r_source, if (parts.size > 1) parts[1] else "")
        views.setOnClickPendingIntent(
            R.id.r_text,
            WidgetUtils.broadcastIntent(context, ReminderWidgetProvider::class.java, ACTION_NEXT, 301)
        )
        views.setOnClickPendingIntent(
            R.id.r_next,
            WidgetUtils.broadcastIntent(context, ReminderWidgetProvider::class.java, ACTION_NEXT, 302)
        )
        WidgetUtils.launchAppIntent(context, 303)?.let {
            views.setOnClickPendingIntent(R.id.r_header, it)
        }
        return views
    }
}
