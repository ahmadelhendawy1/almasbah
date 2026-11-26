package com.ai4edutech.al_masbah_pro

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import android.net.Uri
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
                            call.argument<String>("voice") ?: "salawat_1"
                        )
                        result.success(true)
                    }
                    "playSalawat" -> {
                        SalawatScheduler.fire(applicationContext, call.argument<String>("voice") ?: "salawat_1")
                        result.success(true)
                    }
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
