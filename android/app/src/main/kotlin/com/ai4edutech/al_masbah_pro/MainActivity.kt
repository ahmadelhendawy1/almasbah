package com.ai4edutech.al_masbah_pro

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.os.PowerManager
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "al_masbah/heading")
            .setStreamHandler(HeadingStreamHandler(applicationContext))
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "al_masbah/native")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getTimeZone" -> result.success(TimeZone.getDefault().id)
                    "updateWidgets" -> {
                        WidgetUtils.updateAll(applicationContext)
                        result.success(true)
                    }
                    "pinWidget" -> result.success(pinWidget(call.argument<String>("kind") ?: "orb"))
                    "configureSalawat" -> {
                        SalawatScheduler.configure(
                            applicationContext,
                            call.argument<Boolean>("enabled") ?: false,
                            call.argument<Int>("interval") ?: 60,
                            call.argument<Int>("start") ?: 8,
                            call.argument<Int>("end") ?: 23,
                            call.argument<String>("voice") ?: "salawat_1",
                            call.argument<Boolean>("respectSilent") ?: false
                        )
                        result.success(true)
                    }
                    "salawatStatus" -> result.success(SalawatScheduler.lastStatus(applicationContext))
                    "configureAdhan" -> {
                        AdhanScheduler.configure(
                            applicationContext,
                            call.argument<Boolean>("enabled") ?: false,
                            call.argument<List<Boolean>>("perPrayer") ?: listOf(true, true, true, true, true),
                            call.argument<String>("path") ?: "",
                            call.argument<String>("fajrPath") ?: "",
                            call.argument<Boolean>("volumeStop") ?: true,
                            call.argument<Boolean>("flipStop") ?: true
                        )
                        result.success(true)
                    }
                    "adhanStatus" -> result.success(AdhanScheduler.status(applicationContext))
                    "configurePreAlert" -> {
                        PreAlertScheduler.configure(
                            applicationContext,
                            call.argument<Boolean>("enabled") ?: false,
                            call.argument<Int>("minutes") ?: 0,
                            call.argument<String>("sound") ?: "recorded",
                            call.argument<Boolean>("fajrHaram") ?: true,
                            call.argument<Boolean>("qiyam") ?: false
                        )
                        result.success(true)
                    }
                    "preAlertStatus" -> result.success(PreAlertScheduler.status(applicationContext))
                    "openUrl" -> {
                        try {
                            startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(call.argument<String>("url") ?: "")).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                            result.success(true)
                        } catch (e: Exception) { result.success(false) }
                    }
                    "placeName" -> {
                        val lat = call.argument<Double>("lat") ?: 0.0
                        val lng = call.argument<Double>("lng") ?: 0.0
                        Thread {
                            val name = try {
                                @Suppress("DEPRECATION")
                                val list = android.location.Geocoder(applicationContext, java.util.Locale("ar"))
                                    .getFromLocation(lat, lng, 1)
                                val a = list?.firstOrNull()
                                (a?.locality ?: a?.subAdminArea ?: a?.adminArea)?.trim()
                            } catch (e: Exception) { null }
                            runOnUiThread { result.success(name) }
                        }.start()
                    }
                    "previewPreAlert" -> {
                        val sound = call.argument<String>("sound") ?: "recorded"
                        val prayer = call.argument<Int>("prayer") ?: 2
                        val path = when (sound) {
                            "qiyam" -> PreAlertScheduler.QIYAM_SOUND
                            "fajr_haram" -> "raw:fajr_haram"
                            "jumuah" -> "raw:chime_2|raw:pre_jumuah"
                            else -> PreAlertScheduler.soundPath(applicationContext, sound, prayer)
                        }
                        result.success(
                            AudioPlayService.start(
                                applicationContext, path, "تجربة التنبيه",
                                "اضغط زر الصوت للإيقاف", "prealert_preview"
                            )
                        )
                    }
                    "ttsArabicStatus" -> {
                        // -1 unknown (never tried), 1 ok, 0 missing
                        val st = WidgetUtils.widgetState(applicationContext)
                        result.success(if (!st.contains("tts_arabic_ok")) -1 else if (st.getBoolean("tts_arabic_ok", false)) 1 else 0)
                    }
                    "openTtsSettings" -> {
                        val ok = try {
                            startActivity(Intent("com.android.settings.TTS_SETTINGS").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); true
                        } catch (e: Exception) {
                            try {
                                startActivity(Intent(Intent.ACTION_VIEW, android.net.Uri.parse("market://details?id=com.google.android.tts")).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); true
                            } catch (e2: Exception) { false }
                        }
                        result.success(ok)
                    }
                    "rescheduleAdhan" -> {
                        AdhanScheduler.schedule(applicationContext)
                        PreAlertScheduler.schedule(applicationContext)
                        result.success(true)
                    }
                    "previewAdhan" -> {
                        val path = call.argument<String>("path") ?: ""
                        result.success(
                            path.isNotEmpty() && AudioPlayService.start(
                                applicationContext, path, "تجربة الأذان",
                                "اضغط زر الصوت أو اقلب الهاتف للإيقاف", "adhan"
                            )
                        )
                    }
                    "stopAudio" -> {
                        AudioPlayService.stop(applicationContext)
                        result.success(true)
                    }
                    "filesDir" -> result.success(applicationContext.filesDir.absolutePath)
                    "hijriToday" -> result.success(HijriUtil.fromGregorian(System.currentTimeMillis(), call.argument<Int>("adjust") ?: 0))
                    "hijriFromGregorian" -> result.success(
                        HijriUtil.fromGregorian(
                            (call.argument<Number>("millis") ?: System.currentTimeMillis()).toLong(),
                            call.argument<Int>("adjust") ?: 0
                        )
                    )
                    "hijriMonth" -> result.success(
                        HijriUtil.month(
                            call.argument<Int>("year") ?: 1448,
                            call.argument<Int>("month") ?: 1,
                            call.argument<Int>("adjust") ?: 0
                        )
                    )
                    "playSalawat" -> {
                        SalawatScheduler.fire(applicationContext, call.argument<String>("voice") ?: "salawat_1")
                        result.success(true)
                    }
                    "batteryUnrestricted" -> {
                        val pm = getSystemService(POWER_SERVICE) as PowerManager
                        result.success(pm.isIgnoringBatteryOptimizations(packageName))
                    }
                    "requestBatteryUnrestricted" -> {
                        try {
                            startActivity(
                                Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
                                    .setData(Uri.parse("package:$packageName"))
                            )
                        } catch (e: Exception) {
                            openBatterySettings()
                        }
                        result.success(true)
                    }
                    "openAutostart" -> result.success(openAutostart())
                    "manufacturer" -> result.success(Build.MANUFACTURER ?: "")
                    "openBatterySettings" -> {
                        openBatterySettings()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun pinWidget(kind: String): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        return try {
            val mgr = getSystemService(AppWidgetManager::class.java) ?: return false
            if (!mgr.isRequestPinAppWidgetSupported) return false
            val cls = when (kind) {
                "prayer" -> PrayerWidgetProvider::class.java
                "reminder" -> ReminderWidgetProvider::class.java
                else -> OrbWidgetProvider::class.java
            }
            mgr.requestPinAppWidget(ComponentName(this, cls), null, null)
        } catch (e: Exception) {
            false
        }
    }

    /** Opens the OEM "auto start / background launch" screen (realme, OPPO, OnePlus, Xiaomi, Vivo, Huawei, Samsung). */
    private fun openAutostart(): Boolean {
        val candidates = listOf(
            ComponentName("com.coloros.safecenter", "com.coloros.safecenter.permission.startup.StartupAppListActivity"),
            ComponentName("com.coloros.safecenter", "com.coloros.safecenter.startupapp.StartupAppListActivity"),
            ComponentName("com.oplus.safecenter", "com.oplus.safecenter.permission.startup.StartupAppListActivity"),
            ComponentName("com.oppo.safe", "com.oppo.safe.permission.startup.StartupAppListActivity"),
            ComponentName("com.miui.securitycenter", "com.miui.permcenter.autostart.AutoStartManagementActivity"),
            ComponentName("com.vivo.permissionmanager", "com.vivo.permissionmanager.activity.BgStartUpManagerActivity"),
            ComponentName("com.iqoo.secure", "com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity"),
            ComponentName("com.huawei.systemmanager", "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity"),
            ComponentName("com.huawei.systemmanager", "com.huawei.systemmanager.optimize.process.ProtectActivity"),
            ComponentName("com.samsung.android.lool", "com.samsung.android.sm.battery.ui.BatteryActivity"),
            ComponentName("com.asus.mobilemanager", "com.asus.mobilemanager.autostart.AutoStartActivity")
        )
        for (c in candidates) {
            try {
                startActivity(Intent().setComponent(c).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                return true
            } catch (_: Exception) {
            }
        }
        try {
            startActivity(
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).setData(Uri.parse("package:$packageName"))
            )
        } catch (_: Exception) {
        }
        return false
    }

    private fun openBatterySettings() {
        try {
            startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
        } catch (e: Exception) {
            try {
                startActivity(
                    Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                        .setData(Uri.parse("package:$packageName"))
                )
            } catch (_: Exception) {
            }
        }
    }
}
