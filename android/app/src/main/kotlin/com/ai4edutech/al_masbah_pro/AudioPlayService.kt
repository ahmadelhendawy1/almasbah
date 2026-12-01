package com.ai4edutech.al_masbah_pro

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.VolumeProvider
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import java.util.Locale

/**
 * Foreground service that plays the adhan (or a salawat clip) reliably in the background.
 * Stops on: the notification's "إيقاف" button, ANY volume key, or turning the phone face-down.
 */
class AudioPlayService : Service(), SensorEventListener {

    companion object {
        const val ACTION_PLAY = "com.ai4edutech.al_masbah_pro.AUDIO_PLAY"
        const val ACTION_STOP = "com.ai4edutech.al_masbah_pro.AUDIO_STOP"
        const val EXTRA_PATH = "path"        // absolute file path, "raw:salawat_1", "raw:chime_2" or "tts:<arabic text>"
        const val EXTRA_TITLE = "title"
        const val EXTRA_TEXT = "text"
        const val EXTRA_KIND = "kind"        // adhan | salawat | prealert | prealert_preview
        private const val CHANNEL_ID = "adhan_playback"
        private const val NOTIF_ID = 7101

        fun start(ctx: Context, path: String, title: String, text: String, kind: String): Boolean {
            val i = Intent(ctx, AudioPlayService::class.java).setAction(ACTION_PLAY)
                .putExtra(EXTRA_PATH, path).putExtra(EXTRA_TITLE, title)
                .putExtra(EXTRA_TEXT, text).putExtra(EXTRA_KIND, kind)
            return try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) ctx.startForegroundService(i) else ctx.startService(i)
                true
            } catch (e: Exception) {
                false // e.g. background-start not allowed (no exact-alarm permission)
            }
        }

        fun stop(ctx: Context) {
            try { ctx.startService(Intent(ctx, AudioPlayService::class.java).setAction(ACTION_STOP)) } catch (_: Exception) {}
        }
    }

    private var player: MediaPlayer? = null
    private var session: MediaSession? = null
    private var sensorManager: SensorManager? = null
    private var faceDownSince = 0L
    private var wasFaceUp = false
    private var volumeReceiver: BroadcastReceiver? = null
    private val handler = Handler(Looper.getMainLooper())
    private var startedAt = 0L
    private var tts: TextToSpeech? = null
    private val queue = ArrayDeque<String>()
    private var curKind = "adhan"
    private var curTitle = ""
    private var curText = ""

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopEverything(); return START_NOT_STICKY
        }
        val path = intent?.getStringExtra(EXTRA_PATH) ?: run { stopSelf(); return START_NOT_STICKY }
        val title = intent.getStringExtra(EXTRA_TITLE) ?: "مسبحتي"
        val text = intent.getStringExtra(EXTRA_TEXT) ?: ""
        val kind = intent.getStringExtra(EXTRA_KIND) ?: "adhan"

        val notification = buildNotification(title, text)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIF_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else {
            startForeground(NOTIF_ID, notification)
        }
        releasePlayer()
        releaseTts()
        curKind = kind; curTitle = title; curText = text
        startedAt = System.currentTimeMillis()
        // a path can be a sequence: "raw:chime_2|raw:pre_2|gap:700|raw:pre_2"
        queue.clear()
        queue.addAll(path.split("|").filter { it.isNotBlank() })
        afterSound()
        if (kind == "adhan" || kind.startsWith("prealert")) {
            if (WidgetUtils.widgetState(this).getBoolean("adhan_volume_stop", true)) setupVolumeStop()
            if (WidgetUtils.widgetState(this).getBoolean("adhan_flip_stop", true)) setupFlipStop()
        }
        // safety: never play longer than 8 minutes
        handler.postDelayed({ stopEverything() }, 8 * 60_000L)
        return START_NOT_STICKY
    }

    private fun play(path: String) {
        try {
            val mp = MediaPlayer()
            mp.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
            )
            if (path.startsWith("raw:")) {
                val res = when (path.removePrefix("raw:")) {
                    "salawat_2" -> R.raw.salawat_2
                    "salawat_3" -> R.raw.salawat_3
                    "salawat_4" -> R.raw.salawat_4
                    "chime_1" -> R.raw.chime_1
                    "chime_2" -> R.raw.chime_2
                    "chime_3" -> R.raw.chime_3
                    "chime_4" -> R.raw.chime_4
                    "pre_0" -> R.raw.pre_0
                    "pre_1" -> R.raw.pre_1
                    "pre_2" -> R.raw.pre_2
                    "pre_3" -> R.raw.pre_3
                    "pre_4" -> R.raw.pre_4
                    "pre_jumuah" -> R.raw.pre_jumuah
                    "fajr_haram" -> R.raw.fajr_haram
                    else -> R.raw.salawat_1
                }
                mp.setDataSource(this, Uri.parse("android.resource://$packageName/$res"))
            } else {
                mp.setDataSource(path)
            }
            mp.setOnCompletionListener { afterSound() }
            mp.setOnErrorListener { _, _, _ -> afterSound(); true }
            mp.setOnPreparedListener { it.start() }
            mp.prepareAsync()
            player = mp
        } catch (e: Exception) {
            stopEverything()
        }
    }

    /** Plays the next item of the sequence, or stops when it is empty. */
    private fun afterSound() {
        releasePlayer()
        val next = queue.removeFirstOrNull() ?: run { stopEverything(); return }
        when {
            next.startsWith("gap:") ->
                handler.postDelayed({ afterSound() }, next.removePrefix("gap:").toLongOrNull() ?: 600L)
            next.startsWith("tts:") -> speak(next.removePrefix("tts:"))
            else -> play(next)
        }
    }

    // ---- Arabic text-to-speech ("اقتربت صلاة العصر"), said twice
    private fun speak(text: String) {
        try {
            tts = TextToSpeech(this) { status ->
                val t = tts
                if (t == null || status != TextToSpeech.SUCCESS) {
                    markTts(false); releaseTts(); afterSound(); return@TextToSpeech
                }
                var r = t.setLanguage(Locale("ar", "EG"))
                if (r < 0) r = t.setLanguage(Locale("ar"))
                if (r < 0) {
                    // no Arabic voice on this phone: ring a bell instead of the words
                    markTts(false)
                    releaseTts()
                    queue.removeAll { it.startsWith("tts:") }
                    play("raw:chime_3")
                    return@TextToSpeech
                }
                markTts(true)
                t.setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build()
                )
                t.setSpeechRate(0.85f)
                t.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                    override fun onStart(id: String?) {}
                    override fun onDone(id: String?) { handler.post { releaseTts(); afterSound() } }
                    @Deprecated("old api")
                    override fun onError(id: String?) { handler.post { releaseTts(); afterSound() } }
                })
                t.speak(text, TextToSpeech.QUEUE_FLUSH, null, "say")
            }
        } catch (e: Exception) {
            markTts(false); afterSound()
        }
    }

    private fun markTts(ok: Boolean) {
        WidgetUtils.widgetState(this).edit().putBoolean("tts_arabic_ok", ok).apply()
    }

    private fun releaseTts() {
        try { tts?.stop(); tts?.shutdown() } catch (_: Exception) {}
        tts = null
    }

    // ---- stop with volume keys: an active MediaSession with a remote VolumeProvider
    // receives every volume key press (even at min/max volume).
    private fun setupVolumeStop() {
        try {
            val s = MediaSession(this, "AlMasbahAdhan")
            s.setPlaybackToRemote(object : VolumeProvider(VOLUME_CONTROL_RELATIVE, 100, 50) {
                override fun onAdjustVolume(direction: Int) {
                    if (System.currentTimeMillis() - startedAt > 800) handler.post { stopEverything() }
                }
            })
            s.setPlaybackState(
                PlaybackState.Builder()
                    .setState(PlaybackState.STATE_PLAYING, 0, 1f)
                    .setActions(PlaybackState.ACTION_STOP or PlaybackState.ACTION_PAUSE)
                    .build()
            )
            s.setCallback(object : MediaSession.Callback() {
                override fun onStop() { stopEverything() }
                override fun onPause() { stopEverything() }
            })
            s.isActive = true
            session = s
        } catch (_: Exception) {}
        // backup: some phones still change the stream volume instead
        try {
            val r = object : BroadcastReceiver() {
                override fun onReceive(c: Context?, i: Intent?) {
                    if (System.currentTimeMillis() - startedAt > 800) stopEverything()
                }
            }
            if (Build.VERSION.SDK_INT >= 33) {
                registerReceiver(r, IntentFilter("android.media.VOLUME_CHANGED_ACTION"), Context.RECEIVER_EXPORTED)
            } else {
                registerReceiver(r, IntentFilter("android.media.VOLUME_CHANGED_ACTION"))
            }
            volumeReceiver = r
        } catch (_: Exception) {}
    }

    // ---- stop by turning the phone face-down
    private fun setupFlipStop() {
        val sm = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val acc = sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) ?: return
        sensorManager = sm
        sm.registerListener(this, acc, SensorManager.SENSOR_DELAY_NORMAL)
    }

    override fun onSensorChanged(event: SensorEvent) {
        val z = event.values[2]
        if (z > 3f) { wasFaceUp = true; faceDownSince = 0L }
        if (z < -8f) {
            val now = System.currentTimeMillis()
            if (faceDownSince == 0L) faceDownSince = now
            // phone already lying face-down when the adhan starts doesn't count:
            // it must be flipped (seen face-up first, or after 2 s)
            if (now - faceDownSince > 600 && (wasFaceUp || now - startedAt > 2000) && now - startedAt > 1000) {
                stopEverything()
            }
        } else if (z > -6f) {
            faceDownSince = 0L
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    private fun buildNotification(title: String, text: String): Notification {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val builder: Notification.Builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                val ch = NotificationChannel(CHANNEL_ID, "الأذان", NotificationManager.IMPORTANCE_HIGH)
                ch.description = "تشغيل الأذان عند دخول وقت الصلاة"
                ch.setSound(null, null)
                nm.createNotificationChannel(ch)
            }
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION") Notification.Builder(this)
        }
        val stopPi = PendingIntent.getService(
            this, 7102, Intent(this, AudioPlayService::class.java).setAction(ACTION_STOP),
            WidgetUtils.immutableFlags()
        )
        builder.setSmallIcon(R.drawable.ic_stat_tasbih)
            .setContentTitle(title)
            .setContentText(text)
            .setOngoing(true)
            .setCategory(Notification.CATEGORY_ALARM)
            .setDeleteIntent(stopPi)
        @Suppress("DEPRECATION")
        builder.addAction(Notification.Action.Builder(0, "إيقاف", stopPi).build())
        WidgetUtils.launchAppIntent(this, 7103)?.let { builder.setContentIntent(it) }
        return builder.build()
    }

    private fun releasePlayer() {
        try { player?.stop() } catch (_: Exception) {}
        try { player?.release() } catch (_: Exception) {}
        player = null
    }

    private fun stopEverything() {
        handler.removeCallbacksAndMessages(null)
        val wasPreAlert = curKind == "prealert"
        queue.clear()
        releasePlayer()
        releaseTts()
        if (wasPreAlert) PreAlertScheduler.quietNotification(this, curTitle, curText)
        curKind = "done"
        try { session?.isActive = false; session?.release() } catch (_: Exception) {}
        session = null
        try { volumeReceiver?.let { unregisterReceiver(it) } } catch (_: Exception) {}
        volumeReceiver = null
        try { sensorManager?.unregisterListener(this) } catch (_: Exception) {}
        sensorManager = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION") stopForeground(true)
        }
        stopSelf()
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        releasePlayer()
        releaseTts()
        try { session?.release() } catch (_: Exception) {}
        try { volumeReceiver?.let { unregisterReceiver(it) } } catch (_: Exception) {}
        try { sensorManager?.unregisterListener(this) } catch (_: Exception) {}
        super.onDestroy()
    }
}
