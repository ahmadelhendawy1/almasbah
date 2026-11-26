package com.ai4edutech.al_masbah_pro

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import org.json.JSONArray
import org.json.JSONObject

/** Shared helpers for the three home-screen widgets.
 *  Data comes from Flutter's SharedPreferences file ("flutter." prefix). */
object WidgetUtils {
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"

    fun prefs(ctx: Context): SharedPreferences =
        ctx.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)

    fun widgetState(ctx: Context): SharedPreferences =
        ctx.getSharedPreferences("al_masbah_widgets", Context.MODE_PRIVATE)

    fun getString(ctx: Context, key: String): String? =
        try { prefs(ctx).getString("flutter.$key", null) } catch (e: Exception) { null }

    fun getLong(ctx: Context, key: String, def: Long): Long {
        val p = prefs(ctx)
        return try {
            p.getLong("flutter.$key", def)
        } catch (e: ClassCastException) {
            try { p.getInt("flutter.$key", def.toInt()).toLong() } catch (e2: Exception) { def }
        }
    }

    fun getBool(ctx: Context, key: String, def: Boolean): Boolean =
        try { prefs(ctx).getBoolean("flutter.$key", def) } catch (e: Exception) { def }

    fun counts(ctx: Context): JSONObject =
        try { JSONObject(getString(ctx, "counts") ?: "{}") } catch (e: Exception) { JSONObject() }

    fun saveCounts(ctx: Context, obj: JSONObject) {
        prefs(ctx).edit().putString("flutter.counts", obj.toString()).commit()
    }

    fun tips(ctx: Context): JSONArray =
        try { JSONArray(getString(ctx, "w_tips_json") ?: "[]") } catch (e: Exception) { JSONArray() }

    fun launchAppIntent(ctx: Context, requestCode: Int): PendingIntent? {
        val intent = ctx.packageManager.getLaunchIntentForPackage(ctx.packageName) ?: return null
        intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED
        return PendingIntent.getActivity(ctx, requestCode, intent, immutableFlags())
    }

    fun broadcastIntent(ctx: Context, cls: Class<*>, action: String, requestCode: Int): PendingIntent {
        val intent = Intent(ctx, cls).setAction(action)
        return PendingIntent.getBroadcast(ctx, requestCode, intent, immutableFlags())
    }

    fun immutableFlags(): Int =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M)
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        else PendingIntent.FLAG_UPDATE_CURRENT

    @Suppress("DEPRECATION")
    fun vibrate(ctx: Context, millis: Long) {
        if (!getBool(ctx, "vibrationEnabled", true)) return
        try {
            val v = ctx.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator ?: return
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                v.vibrate(VibrationEffect.createOneShot(millis, VibrationEffect.DEFAULT_AMPLITUDE))
            } else {
                v.vibrate(millis)
            }
        } catch (_: Exception) {
        }
    }

    /** Redraw every widget instance of every provider. */
    fun updateAll(ctx: Context) {
        val mgr = AppWidgetManager.getInstance(ctx)
        for (cls in listOf(
            OrbWidgetProvider::class.java,
            PrayerWidgetProvider::class.java,
            ReminderWidgetProvider::class.java
        )) {
            val ids = mgr.getAppWidgetIds(ComponentName(ctx, cls))
            if (ids.isEmpty()) continue
            val intent = Intent(ctx, cls)
                .setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
                .putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
            ctx.sendBroadcast(intent)
        }
    }

    fun shorten(text: String, max: Int): String =
        if (text.length <= max) text else text.substring(0, max).trimEnd() + "…"
}
