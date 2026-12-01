package com.ai4edutech.al_masbah_pro

import android.app.AlarmManager
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.util.Calendar

/** Home-screen prayer times: next prayer with live countdown + the day's six times. */
class PrayerWidgetProvider : AppWidgetProvider() {

    companion object {
        const val ACTION_REFRESH = "com.ai4edutech.al_masbah_pro.PRAYER_REFRESH"
        private val NAME_IDS = intArrayOf(R.id.p_name0, R.id.p_name1, R.id.p_name2, R.id.p_name3, R.id.p_name4, R.id.p_name5)
        private val TIME_IDS = intArrayOf(R.id.p_time0, R.id.p_time1, R.id.p_time2, R.id.p_time3, R.id.p_time4, R.id.p_time5)
        private val ICONS = arrayOf("🌄", "🌅", "☀️", "🌤️", "🌇", "🌃")
        private val ICON_IDS = intArrayOf(R.id.p_icon0, R.id.p_icon1, R.id.p_icon2, R.id.p_icon3, R.id.p_icon4, R.id.p_icon5)
        private val GOLD = Color.parseColor("#F2C94C")
        private val WHITE = Color.parseColor("#F5F1E6")
        private val DIM = Color.parseColor("#8FB5A3")
    }

    override fun onUpdate(context: Context, mgr: AppWidgetManager, ids: IntArray) {
        for (id in ids) mgr.updateAppWidget(id, build(context))
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_REFRESH ||
            intent.action == Intent.ACTION_TIME_CHANGED ||
            intent.action == Intent.ACTION_TIMEZONE_CHANGED ||
            intent.action == Intent.ACTION_DATE_CHANGED
        ) {
            val mgr = AppWidgetManager.getInstance(context)
            val ids = mgr.getAppWidgetIds(ComponentName(context, PrayerWidgetProvider::class.java))
            for (id in ids) mgr.updateAppWidget(id, build(context))
        }
    }

    private fun fmt(ms: Long): String {
        val c = Calendar.getInstance()
        c.timeInMillis = ms
        val h = c.get(Calendar.HOUR_OF_DAY)
        val m = c.get(Calendar.MINUTE)
        val h12 = if (h % 12 == 0) 12 else h % 12
        val suffix = if (h < 12) "ص" else "م"
        return String.format("%d:%02d %s", h12, m, suffix)
    }

    private fun build(context: Context): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_prayer)
        WidgetUtils.launchAppIntent(context, 201)?.let {
            views.setOnClickPendingIntent(R.id.prayer_root, it)
        }

        val raw = WidgetUtils.getString(context, "w_prayer_json")
        if (raw == null) {
            views.setTextViewText(R.id.p_city, "مسبحتي")
            views.setTextViewText(R.id.p_next_name, "افتح التطبيق مرة لحساب المواقيت")
            views.setViewVisibility(R.id.p_countdown, View.GONE)
            return views
        }

        try {
            val json = JSONObject(raw)
            val names = json.getJSONArray("names")
            val days = json.getJSONArray("days")
            val now = System.currentTimeMillis()
            views.setTextViewText(R.id.p_city, json.optString("city", ""))

            // find today's row (first day whose isha is still ahead or last day)
            var dayIdx = 0
            for (d in 0 until days.length()) {
                val row = days.getJSONArray(d)
                val isha = row.getLong(5)
                val startOfDay = Calendar.getInstance().apply {
                    timeInMillis = row.getLong(0)
                    set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0)
                    set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
                }.timeInMillis
                if (now >= startOfDay && now < startOfDay + 24L * 3600 * 1000) { dayIdx = d; break }
                if (isha > now) { dayIdx = d; break }
            }
            val today = days.getJSONArray(dayIdx)

            // next prayer (skip sunrise index 1)
            var nextMs = -1L
            var nextName = ""
            var nextSlot = -1
            outer@ for (d in dayIdx until days.length()) {
                val row = days.getJSONArray(d)
                for (i in 0 until 6) {
                    if (i == 1) continue
                    val t = row.getLong(i)
                    if (t > now) {
                        nextMs = t; nextName = "${ICONS[i]} " + names.getString(i)
                        nextSlot = if (d == dayIdx) i else -1
                        break@outer
                    }
                }
            }

            for (i in 0 until 6) {
                views.setTextViewText(NAME_IDS[i], names.getString(i))
                views.setTextViewText(TIME_IDS[i], fmt(today.getLong(i)))
                val color = when {
                    i == nextSlot -> GOLD
                    today.getLong(i) < now -> DIM
                    else -> WHITE
                }
                views.setTextColor(NAME_IDS[i], color)
                // the next prayer's icon is a bit bigger
                views.setTextViewTextSize(ICON_IDS[i], android.util.TypedValue.COMPLEX_UNIT_SP, if (i == nextSlot) 21f else 16f)
                views.setTextColor(TIME_IDS[i], color)
            }

            if (nextMs > 0) {
                views.setTextViewText(R.id.p_next_name, "$nextName  •  ${fmt(nextMs)}")
                views.setViewVisibility(R.id.p_countdown, View.VISIBLE)
                val base = SystemClock.elapsedRealtime() + (nextMs - now)
                views.setChronometer(R.id.p_countdown, base, null, true)
                views.setChronometerCountDown(R.id.p_countdown, true)
                scheduleRefresh(context, nextMs + 1000)
            } else {
                views.setTextViewText(R.id.p_next_name, "افتح التطبيق لتحديث المواقيت")
                views.setViewVisibility(R.id.p_countdown, View.GONE)
            }
        } catch (e: Exception) {
            views.setTextViewText(R.id.p_next_name, "افتح التطبيق لتحديث المواقيت")
            views.setViewVisibility(R.id.p_countdown, View.GONE)
        }
        return views
    }

    private fun scheduleRefresh(context: Context, at: Long) {
        try {
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val pi = WidgetUtils.broadcastIntent(context, PrayerWidgetProvider::class.java, ACTION_REFRESH, 202)
            am.set(AlarmManager.RTC, at, pi)
        } catch (_: Exception) {
        }
    }
}
