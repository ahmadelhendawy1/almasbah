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
 * Sound: "voice" (Arabic text-to-speech after a soft chime) or "chime_1".."chime_4".
 * Re-plans itself after every alert, from the same 7-day table the adhan uses.
 */
object PreAlertScheduler {
    const val ACTION_FIRE = "com.ai4edutech.al_masbah_pro.PREALERT_FIRE"
    private const val REQ = 960
    private const val NOTIF_ID = 7201
    private const val CHANNEL = "prayer_prealert_quiet"
    private val FIVE = intArrayOf(0, 2, 3, 4, 5)
    val NAMES = arrayOf("الفجر", "الظهر", "العصر", "المغرب", "العشاء")

    fun configure(ctx: Context, enabled: Boolean, minutes: Int, sound: String) {
        WidgetUtils.widgetState(ctx).edit()
            .putBoolean("pre_enabled", enabled)
            .putInt("pre_minutes", minutes)
            .putString("pre_sound", sound)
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

    fun spokenText(prayer: Int) = "اقتربت صلاة ${NAMES.getOrElse(prayer) { "" }}"

    /** Path understood by AudioPlayService for the chosen sound. */
    fun soundPath(sound: String, prayer: Int): String =
        if (sound.startsWith("chime_")) "raw:$sound" else "tts:${spokenText(prayer)}"

    fun titleFor(ctx: Context, prayer: Int): String {
        val m = WidgetUtils.widgetState(ctx).getInt("pre_minutes", 10)
        return "باقي $m دقيقة على صلاة ${NAMES.getOrElse(prayer) { "" }}"
    }

    fun fire(ctx: Context, prayer: Int) {
        val st = WidgetUtils.widgetState(ctx)
        val sound = st.getString("pre_sound", "voice") ?: "voice"
        val title = titleFor(ctx, prayer)
        val text = "${spokenText(prayer)} — استعد وجدّد وضوءك 💧"
        val ok = AudioPlayService.start(ctx, soundPath(sound, prayer), title, text, "prealert")
        val f = java.text.SimpleDateFormat("EEEE hh:mm a", java.util.Locale("ar"))
        st.edit().putString("pre_last", "${f.format(java.util.Date())} — ${NAMES[prayer]}" +
            if (ok) "" else " (منع النظام الصوت)").apply()
        if (!ok) quietNotification(ctx, title, text)
    }

    fun status(ctx: Context): String {
        val st = WidgetUtils.widgetState(ctx)
        if (!st.getBoolean("pre_enabled", false)) return ""
        val next = st.getString("pre_next", "") ?: ""
        val last = st.getString("pre_last", "") ?: ""
        return listOf(
            if (next.isNotEmpty()) "التنبيه القادم: $next" else "",
            if (last.isNotEmpty()) "آخر تنبيه: $last" else ""
        ).filter { it.isNotEmpty() }.joinToString("\n")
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
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            "android.intent.action.QUICKBOOT_POWERON" -> PreAlertScheduler.schedule(context)
        }
    }
}
