package com.ai4edutech.al_masbah_pro

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONObject

/**
 * Voice / sound alert N minutes before each prayer ("اقتربت صلاة العصر").
 * Sound: "recorded" (real voice clips, Jumu'ah clip on Friday, Makkah "الصلاة خير من النوم"
 * for Fajr if chosen), "voice" (phone text-to-speech) or "chime_1".."chime_4".
 * Also plans the optional Qiyam al-Layl alarm (start of the last third of the night).
 * Re-plans itself after every alert, from the same 7-day table the adhan uses.
 */
object PreAlertScheduler {
    const val ACTION_FIRE = "com.ai4edutech.al_masbah_pro.PREALERT_FIRE"
    private const val REQ = 960
    private const val NOTIF_ID = 7201
    private const val CHANNEL = "prayer_prealert_quiet"
    private val FIVE = intArrayOf(0, 2, 3, 4, 5)
    val NAMES = arrayOf("الفجر", "الظهر", "العصر", "المغرب", "العشاء")

    fun configure(ctx: Context, enabled: Boolean, minutes: Int, sound: String,
                  fajrHaram: Boolean, qiyam: Boolean) {
        WidgetUtils.widgetState(ctx).edit()
            .putBoolean("pre_enabled", enabled)
            .putInt("pre_minutes", minutes)
            .putString("pre_sound", sound)
            .putBoolean("pre_fajr_haram", fajrHaram)
            .putBoolean("qiyam_enabled", qiyam)
            .apply()
        schedule(ctx)
    }

    private fun pending(ctx: Context, prayer: Int, at: Long): PendingIntent =
        PendingIntent.getBroadcast(
            ctx, REQ,
            Intent(ctx, PreAlertReceiver::class.java).setAction(ACTION_FIRE)
                .putExtra("prayer", prayer).putExtra("at", at),
            WidgetUtils.immutableFlags()
        )

    fun schedule(ctx: Context) {
        scheduleQiyam(ctx)
        val st = WidgetUtils.widgetState(ctx)
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        am.cancel(pending(ctx, 0, 0))
        val minutes = st.getInt("pre_minutes", 0)
        if (!st.getBoolean("pre_enabled", false) || minutes <= 0) return
        val raw = WidgetUtils.getString(ctx, "w_prayer_json") ?: return
        var found: Pair<Int, Long>? = null
        try {
            val days = JSONObject(raw).getJSONArray("days")
            val now = System.currentTimeMillis()
            loop@ for (d in 0 until days.length()) {
                val row = days.getJSONArray(d)
                for (p in 0 until 5) {
                    val at = row.getLong(FIVE[p]) - minutes * 60_000L
                    if (at > now + 3000) { found = Pair(p, at); break@loop }
                }
            }
        } catch (_: Exception) {}
        val (p, at) = found ?: return
        val pi = pending(ctx, p, at)
        val exactOk = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
        try {
            if (exactOk) am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
            else am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        } catch (e: SecurityException) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        }
        val f = java.text.SimpleDateFormat("hh:mm a", java.util.Locale("ar"))
        st.edit().putString("pre_next", "${NAMES[p]} ${f.format(java.util.Date(at))}").apply()
    }

    fun spokenText(prayer: Int, friday: Boolean = false) =
        if (prayer == 1 && friday) "اقتربت صلاة الجمعة" else "اقتربت صلاة ${NAMES.getOrElse(prayer) { "" }}"

    private fun isFriday(): Boolean =
        java.util.Calendar.getInstance().get(java.util.Calendar.DAY_OF_WEEK) == java.util.Calendar.FRIDAY

    /** Sequence understood by AudioPlayService for the chosen sound. */
    fun soundPath(ctx: Context, sound: String, prayer: Int, friday: Boolean = isFriday()): String {
        val fajrHaram = WidgetUtils.widgetState(ctx).getBoolean("pre_fajr_haram", true)
        if (prayer == 0 && fajrHaram && sound != "notification") return "raw:fajr_haram"
        return when {
            sound.startsWith("chime_") -> "raw:$sound"
            sound == "voice" -> "raw:chime_2|tts:${spokenText(prayer, friday)}|gap:700|tts:${spokenText(prayer, friday)}"
            else -> {
                val clip = if (prayer == 1 && friday) "raw:pre_jumuah" else "raw:pre_$prayer"
                "raw:chime_2|$clip|gap:800|$clip"
            }
        }
    }

    fun titleFor(ctx: Context, prayer: Int): String {
        val m = WidgetUtils.widgetState(ctx).getInt("pre_minutes", 10)
        return "باقي $m دقيقة على صلاة ${NAMES.getOrElse(prayer) { "" }}"
    }

    fun fire(ctx: Context, prayer: Int) {
        val st = WidgetUtils.widgetState(ctx)
        val sound = st.getString("pre_sound", "recorded") ?: "recorded"
        val friday = isFriday()
        val title = if (prayer == 1 && friday) titleFor(ctx, prayer).replace("الظهر", "الجمعة") else titleFor(ctx, prayer)
        val text = "${spokenText(prayer, friday)} — استعد وجدّد وضوءك 💧"
        val ok = AudioPlayService.start(ctx, soundPath(ctx, sound, prayer, friday), title, text, "prealert")
        val f = java.text.SimpleDateFormat("EEEE hh:mm a", java.util.Locale("ar"))
        st.edit().putString("pre_last", "${f.format(java.util.Date())} — ${NAMES[prayer]}" +
            if (ok) "" else " (منع النظام الصوت)").apply()
        if (!ok) quietNotification(ctx, title, text)
    }

    fun status(ctx: Context): String {
        val st = WidgetUtils.widgetState(ctx)
        val next = st.getString("pre_next", "") ?: ""
        val last = st.getString("pre_last", "") ?: ""
        val q = st.getString("qiyam_next", "") ?: ""
        return listOf(
            if (st.getBoolean("pre_enabled", false) && next.isNotEmpty()) "التنبيه القادم: $next" else "",
            if (st.getBoolean("pre_enabled", false) && last.isNotEmpty()) "آخر تنبيه: $last" else "",
            if (st.getBoolean("qiyam_enabled", false) && q.isNotEmpty()) "قيام الليل: $q" else ""
        ).filter { it.isNotEmpty() }.joinToString("\n")
    }

    // ------------------------------------------------------------ Qiyam al-Layl
    const val ACTION_QIYAM = "com.ai4edutech.al_masbah_pro.QIYAM_FIRE"
    private const val REQ_QIYAM = 961
    const val QIYAM_SOUND = "raw:chime_4|gap:400|tts:حان وقت قيام الليل، الثلث الأخير من الليل|gap:600|raw:chime_1"

    private fun qiyamPending(ctx: Context, at: Long): PendingIntent =
        PendingIntent.getBroadcast(
            ctx, REQ_QIYAM,
            Intent(ctx, PreAlertReceiver::class.java).setAction(ACTION_QIYAM).putExtra("at", at),
            WidgetUtils.immutableFlags()
        )

    /** Start of the last third of the night: maghrib of day d → fajr of day d+1. */
    fun scheduleQiyam(ctx: Context) {
        val st = WidgetUtils.widgetState(ctx)
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        am.cancel(qiyamPending(ctx, 0))
        if (!st.getBoolean("qiyam_enabled", false)) return
        val raw = WidgetUtils.getString(ctx, "w_prayer_json") ?: return
        var at = -1L
        try {
            val days = JSONObject(raw).getJSONArray("days")
            val now = System.currentTimeMillis()
            // night before day 0 is unknown; use day0 fajr - (fajr..maghrib of day0 mirrored) via day d / d+1 pairs
            for (d in 0 until days.length() - 1) {
                val maghrib = days.getJSONArray(d).getLong(4)
                val fajr = days.getJSONArray(d + 1).getLong(0)
                val t = fajr - (fajr - maghrib) / 3
                if (t > now + 3000) { at = t; break }
            }
        } catch (_: Exception) {}
        if (at < 0) return
        val pi = qiyamPending(ctx, at)
        val exactOk = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
        try {
            if (exactOk) am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
            else am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        } catch (e: SecurityException) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        }
        val f = java.text.SimpleDateFormat("hh:mm a", java.util.Locale("ar"))
        st.edit().putString("qiyam_next", f.format(java.util.Date(at))).apply()
    }

    fun fireQiyam(ctx: Context) {
        val title = "🌙 حان وقت قيام الليل"
        val text = "«ينزل ربنا كل ليلة إلى السماء الدنيا حين يبقى ثلث الليل الآخر»"
        if (!AudioPlayService.start(ctx, QIYAM_SOUND, title, text, "prealert")) {
            quietNotification(ctx, title, text)
        }
    }

    /** Notification that stays after the voice ends — silent (the voice was the sound). */
    fun quietNotification(ctx: Context, title: String, text: String) {
        try {
            val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val b: Notification.Builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                if (nm.getNotificationChannel(CHANNEL) == null) {
                    val ch = NotificationChannel(CHANNEL, "تنبيه قبل الصلاة", NotificationManager.IMPORTANCE_DEFAULT)
                    ch.description = "إشعار قبل الصلاة (الصوت يُشغَّل من التطبيق)"
                    ch.setSound(null, null)
                    nm.createNotificationChannel(ch)
                }
                Notification.Builder(ctx, CHANNEL)
            } else {
                @Suppress("DEPRECATION") Notification.Builder(ctx)
            }
            b.setSmallIcon(R.drawable.ic_stat_tasbih).setContentTitle(title).setContentText(text)
                .setAutoCancel(true)
            WidgetUtils.launchAppIntent(ctx, 962)?.let { b.setContentIntent(it) }
            nm.notify(NOTIF_ID, b.build())
        } catch (_: Exception) {}
    }
}

class PreAlertReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            PreAlertScheduler.ACTION_FIRE -> {
                val at = intent.getLongExtra("at", 0L)
                if (at == 0L || System.currentTimeMillis() - at < 5 * 60_000L) {
                    PreAlertScheduler.fire(context, intent.getIntExtra("prayer", 1))
                }
                PreAlertScheduler.schedule(context)
            }
            PreAlertScheduler.ACTION_QIYAM -> {
                val at = intent.getLongExtra("at", 0L)
                if (at == 0L || System.currentTimeMillis() - at < 10 * 60_000L) PreAlertScheduler.fireQiyam(context)
                PreAlertScheduler.scheduleQiyam(context)
            }
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            "android.intent.action.QUICKBOOT_POWERON" -> PreAlertScheduler.schedule(context)
        }
    }
}
