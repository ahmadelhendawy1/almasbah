package com.ai4edutech.al_masbah_pro

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import java.util.Calendar

/**
 * "صلِّ على محمد ﷺ" voice reminder.
 * The voice is played by the app itself with MediaPlayer (media volume) instead of
 * relying on a notification-channel sound, which many phones mute or ignore.
 */
object SalawatScheduler {
    const val ACTION_FIRE = "com.ai4edutech.al_masbah_pro.SALAWAT_FIRE"
    private const val CHANNEL_ID = "salawat_voice_native"
    private const val NOTIF_ID = 7001
    private const val REQ = 900

    private val BODIES = arrayOf(
        "اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ",
        "مَنْ صَلَّى عَلَيَّ صَلَاةً صَلَّى اللَّهُ عَلَيْهِ بِهَا عَشْرًا",
        "صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ",
        "اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ"
    )

    private fun prefs(ctx: Context) = WidgetUtils.widgetState(ctx)

    fun configure(ctx: Context, enabled: Boolean, interval: Int, start: Int, end: Int, voice: String) {
        prefs(ctx).edit()
            .putBoolean("salawat_enabled", enabled)
            .putInt("salawat_interval", interval.coerceIn(15, 1440))
            .putInt("salawat_start", start.coerceIn(0, 23))
            .putInt("salawat_end", end.coerceIn(0, 23))
            .putString("salawat_voice", voice)
            .apply()
        schedule(ctx)
    }

    private fun firePending(ctx: Context): PendingIntent =
        PendingIntent.getBroadcast(
            ctx, REQ,
            Intent(ctx, SalawatReceiver::class.java).setAction(ACTION_FIRE),
            WidgetUtils.immutableFlags()
        )

    fun schedule(ctx: Context) {
        val p = prefs(ctx)
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pi = firePending(ctx)
        am.cancel(pi)
        if (!p.getBoolean("salawat_enabled", false)) return
        val next = nextTime(
            p.getInt("salawat_interval", 60),
            p.getInt("salawat_start", 8),
            p.getInt("salawat_end", 23)
        )
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !am.canScheduleExactAlarms()) {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, pi)
            } else {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, pi)
            }
        } catch (e: SecurityException) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, pi)
        }
    }

    /** Next slot = start + k*interval inside the [start, end] window (window may cross midnight). */
    fun nextTime(interval: Int, startHour: Int, endHour: Int, now: Long = System.currentTimeMillis()): Long {
        val step = interval.coerceIn(15, 1440)
        val startMin = startHour * 60
        var endMin = endHour * 60
        if (endMin <= startMin) endMin += 24 * 60
        var best = Long.MAX_VALUE
        for (dayOffset in -1..1) {
            val base = Calendar.getInstance().apply {
                timeInMillis = now
                set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
                add(Calendar.DAY_OF_YEAR, dayOffset)
            }
            var m = startMin
            while (m <= endMin) {
                val c = (base.clone() as Calendar).apply { add(Calendar.MINUTE, m) }
                val t = c.timeInMillis
                if (t > now + 5000 && t < best) best = t
                m += step
            }
        }
        return if (best == Long.MAX_VALUE) now + step * 60_000L else best
    }

    private fun rawFor(voice: String): Int = when (voice) {
        "salawat_2" -> R.raw.salawat_2
        "salawat_3" -> R.raw.salawat_3
        "salawat_4" -> R.raw.salawat_4
        else -> R.raw.salawat_1
    }

    /** Plays the voice (unless silent / phone on silent) and shows a quiet notification. */
    fun fire(ctx: Context, voiceOverride: String? = null, onDone: () -> Unit = {}) {
        val voice = voiceOverride ?: prefs(ctx).getString("salawat_voice", "salawat_1") ?: "salawat_1"
        showNotification(ctx)
        val am = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val phoneSilent = am.ringerMode == AudioManager.RINGER_MODE_SILENT
        if (voice == "silent" || (phoneSilent && voiceOverride == null)) {
            onDone(); return
        }
        val handler = Handler(Looper.getMainLooper())
        var finished = false
        fun finish(mp: MediaPlayer?) {
            if (finished) return
            finished = true
            try { mp?.release() } catch (_: Exception) {}
            onDone()
        }
        try {
            val mp = MediaPlayer()
            mp.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build()
            )
            mp.setDataSource(ctx, Uri.parse("android.resource://${ctx.packageName}/${rawFor(voice)}"))
            mp.setOnCompletionListener { finish(it) }
            mp.setOnErrorListener { p, _, _ -> finish(p); true }
            mp.setOnPreparedListener { it.start() }
            mp.prepareAsync()
            handler.postDelayed({ finish(mp) }, 15_000)
        } catch (e: Exception) {
            finish(null)
        }
    }

    private fun showNotification(ctx: Context) {
        try {
            val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val builder: Notification.Builder =
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                        val ch = NotificationChannel(CHANNEL_ID, "صلِّ على محمد ﷺ", NotificationManager.IMPORTANCE_DEFAULT)
                        ch.description = "تذكير بالصلاة على النبي ﷺ (الصوت يُشغَّل من التطبيق)"
                        ch.setSound(null, null)
                        nm.createNotificationChannel(ch)
                    }
                    Notification.Builder(ctx, CHANNEL_ID)
                } else {
                    @Suppress("DEPRECATION")
                    Notification.Builder(ctx)
                }
            val st = prefs(ctx)
            val idx = st.getInt("salawat_body_idx", 0)
            st.edit().putInt("salawat_body_idx", idx + 1).apply()
            builder.setSmallIcon(R.drawable.ic_stat_tasbih)
                .setContentTitle("صلِّ على محمد ﷺ")
                .setContentText(BODIES[Math.floorMod(idx, BODIES.size)])
                .setAutoCancel(true)
                .setTimeoutAfter(60_000)
            WidgetUtils.launchAppIntent(ctx, 901)?.let { builder.setContentIntent(it) }
            nm.notify(NOTIF_ID, builder.build())
        } catch (_: Exception) {
        }
    }
}

class SalawatReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            SalawatScheduler.ACTION_FIRE -> {
                val pending = goAsync()
                SalawatScheduler.schedule(context) // plan the next one first
                SalawatScheduler.fire(context) { pending.finish() }
            }
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            "android.intent.action.QUICKBOOT_POWERON" -> SalawatScheduler.schedule(context)
        }
    }
}
