package com.ai4edutech.al_masbah_pro

import android.icu.util.IslamicCalendar
import android.icu.util.TimeZone

/** Hijri dates with Android's built-in ICU Umm al-Qura calendar (+/- day adjustment). */
object HijriUtil {
    private const val DAY = 24L * 3600 * 1000

    private fun cal(): IslamicCalendar {
        val c = IslamicCalendar(TimeZone.getDefault())
        c.calculationType = IslamicCalendar.CalculationType.ISLAMIC_UMALQURA
        return c
    }

    /** [year, month(1-12), day] */
    fun fromGregorian(millis: Long, adjust: Int): List<Int> {
        val c = cal()
        c.timeInMillis = millis + adjust * DAY
        return listOf(
            c.get(IslamicCalendar.YEAR),
            c.get(IslamicCalendar.MONTH) + 1,
            c.get(IslamicCalendar.DAY_OF_MONTH)
        )
    }

    /** {length, start: millis of day 1 at local noon} */
    fun month(year: Int, month: Int, adjust: Int): Map<String, Any> {
        val c = cal()
        c.clear()
        c.set(IslamicCalendar.YEAR, year)
        c.set(IslamicCalendar.MONTH, month - 1)
        c.set(IslamicCalendar.DAY_OF_MONTH, 1)
        c.set(IslamicCalendar.HOUR_OF_DAY, 12)
        val length = c.getActualMaximum(IslamicCalendar.DAY_OF_MONTH)
        return mapOf("length" to length, "start" to (c.timeInMillis - adjust * DAY))
    }
}
