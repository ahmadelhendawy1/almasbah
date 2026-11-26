package com.ai4edutech.al_masbah_pro

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONObject
import java.io.File

/**
 * Schedules the adhan for the next prayer using the 7-day prayer table that
 * Flutter writes (flutter.w_prayer_json). Re-plans itself after every adhan.
 */
object AdhanScheduler {
    const val ACTION_ADHAN = "com.ai4edutech.al_masbah_pro.ADHAN_FIRE"
    private const val REQ = 950
    private val FIVE = intArrayOf(0, 2, 3, 4, 5) // indexes in the 6-time row (skip sunrise)
    private val NAMES = arrayOf("الفجر", "الظهر", "العصر", "المغرب", "العشاء")

    fun configure(ctx: Context, enabled: Boolean, perPrayer: List<Boolean>, normalPath: String,
                  fajrPath: String, volumeStop: Boolean, flipStop: Boolean) {
        val e = WidgetUtils.widgetState(ctx).edit()
            .putBoolean("adhan_enabled", enabled)
            .putString("adhan_path", normalPath)
            .putString("adhan_fajr_path", fajrPath)
            .putBoolean("adhan_volume_stop", volumeStop)
            .putBoolean("adhan_flip_stop", flipStop)
        for (i in 0 until 5) e.putBoolean("adhan_p$i", perPrayer.getOrElse(i) { true })
        e.apply()
        schedule(ctx)
    }

    private fun pending(ctx: Context, prayer: Int, at: Long): PendingIntent =
        PendingIntent.getBroadcast(
            ctx, REQ,
            Intent(ctx, AdhanReceiver::class.java).setAction(ACTION_ADHAN)
                .putExtra("prayer", prayer).putExtra("at", at),
            WidgetUtils.immutableFlags()
        )

    /** Returns (prayerIndex 0..4, timeMillis) of the next enabled prayer, or null. */
    private fun next(ctx: Context): Pair<Int, Long>? {
        val st = WidgetUtils.widgetState(ctx)
        val raw = WidgetUtils.getString(ctx, "w_prayer_json") ?: return null
        return try {
            val days = JSONObject(raw).getJSONArray("days")
            val now = System.currentTimeMillis()
            for (d in 0 until days.length()) {
                val row = days.getJSONArray(d)
                for (p in 0 until 5) {
                    val t = row.getLong(FIVE[p])
                    if (t > now + 3000 && st.getBoolean("adhan_p$p", true)) return Pair(p, t)
                }
            }
            null
        } catch (e: Exception) { null }
    }

    fun schedule(ctx: Context) {
        val st = WidgetUtils.widgetState(ctx)
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        am.cancel(pending(ctx, 0, 0))
        if (!st.getBoolean("adhan_enabled", false)) return
        val (p, t) = next(ctx) ?: return
        val pi = pending(ctx, p, t)
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !am.canScheduleExactAlarms()) {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, t, pi)
            } else {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, t, pi)
            }
        } catch (e: SecurityException) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, t, pi)
        }
    }

    fun fire(ctx: Context, prayer: Int) {
        val st = WidgetUtils.widgetState(ctx)
        val normal = st.getString("adhan_path", "") ?: ""
        val fajr = st.getString("adhan_fajr_path", "") ?: ""
        val path = if (prayer == 0 && fajr.isNotEmpty() && File(fajr).exists()) fajr else normal
        val name = NAMES.getOrElse(prayer) { "" }
        val city = try { JSONObject(WidgetUtils.getString(ctx, "w_prayer_json") ?: "{}").optString("city") } catch (e: Exception) { "" }
        val title = "حان الآن موعد أذان $name"
        val text = "$city • اضغط زر الصوت أو اقلب الهاتف لإيقاف الأذان"
        if (path.isEmpty() || !File(path).exists()) {
            // no adhan file yet: at least an alert
            SalawatScheduler.simpleAlert(ctx, title, city)
            return
        }
        if (!AudioPlayService.start(ctx, path, title, text, "adhan")) {
            SalawatScheduler.simpleAlert(ctx, title, city)
        }
    }
}

class AdhanReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            AdhanScheduler.ACTION_ADHAN -> {
                val at = intent.getLongExtra("at", 0L)
                // ignore alarms that arrive very late (phone was off etc.)
                if (at == 0L || System.currentTimeMillis() - at < 10 * 60_000L) {
                    AdhanScheduler.fire(context, intent.getIntExtra("prayer", 1))
                }
                AdhanScheduler.schedule(context)
            }
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            "android.intent.action.QUICKBOOT_POWERON" -> AdhanScheduler.schedule(context)
        }
    }
}
