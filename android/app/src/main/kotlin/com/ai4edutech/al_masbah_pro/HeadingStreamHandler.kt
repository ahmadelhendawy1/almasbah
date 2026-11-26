package com.ai4edutech.al_masbah_pro

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import io.flutter.plugin.common.EventChannel

/**
 * Streams the phone heading (degrees from TRUE north) for the Qibla compass.
 * - Uses the rotation-vector sensor (fused, stable); falls back to accelerometer+magnetometer.
 * - Converts magnetic north to true north with GeomagneticField (declination).
 * - Reports magnetometer accuracy (0..3) so the app can ask for figure-8 calibration.
 */
class HeadingStreamHandler(private val context: Context) : EventChannel.StreamHandler, SensorEventListener {

    private val sm = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private var sink: EventChannel.EventSink? = null
    private var declination = 0f
    private var accuracy = SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM
    private var smoothed = Float.NaN
    private val gravity = FloatArray(3)
    private val geomagnetic = FloatArray(3)
    private var hasGravity = false
    private var hasMag = false
    private var useRotationVector = false
    private var lastSent = 0L

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        sink = events
        val args = arguments as? Map<*, *>
        val lat = (args?.get("lat") as? Number)?.toFloat()
        val lng = (args?.get("lng") as? Number)?.toFloat()
        if (lat != null && lng != null) {
            declination = GeomagneticField(lat, lng, 0f, System.currentTimeMillis()).declination
        }
        val rv = sm.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        val mag = sm.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
        val acc = sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        if (mag == null) {
            events?.error("NO_SENSOR", "no compass", null)
            return
        }
        useRotationVector = rv != null
        if (rv != null) sm.registerListener(this, rv, SensorManager.SENSOR_DELAY_UI)
        sm.registerListener(this, mag, SensorManager.SENSOR_DELAY_UI) // also for accuracy
        if (!useRotationVector && acc != null) sm.registerListener(this, acc, SensorManager.SENSOR_DELAY_UI)
    }

    override fun onCancel(arguments: Any?) {
        sm.unregisterListener(this)
        sink = null
        smoothed = Float.NaN
    }

    override fun onAccuracyChanged(sensor: Sensor?, acc: Int) {
        if (sensor?.type == Sensor.TYPE_MAGNETIC_FIELD) accuracy = acc
    }

    override fun onSensorChanged(event: SensorEvent) {
        val rot = FloatArray(9)
        when (event.sensor.type) {
            Sensor.TYPE_ROTATION_VECTOR -> {
                SensorManager.getRotationMatrixFromVector(rot, event.values)
                emit(rot)
            }
            Sensor.TYPE_ACCELEROMETER -> {
                System.arraycopy(event.values, 0, gravity, 0, 3); hasGravity = true
                tryLegacy(rot)
            }
            Sensor.TYPE_MAGNETIC_FIELD -> {
                accuracy = event.accuracy
                System.arraycopy(event.values, 0, geomagnetic, 0, 3); hasMag = true
                if (!useRotationVector) tryLegacy(rot)
            }
        }
    }

    private fun tryLegacy(rot: FloatArray) {
        if (!hasGravity || !hasMag) return
        if (SensorManager.getRotationMatrix(rot, null, gravity, geomagnetic)) emit(rot)
    }

    private fun emit(rot: FloatArray) {
        val orientation = FloatArray(3)
        SensorManager.getOrientation(rot, orientation)
        var az = Math.toDegrees(orientation[0].toDouble()).toFloat() + declination
        az = ((az % 360f) + 360f) % 360f
        // low-pass filter on the circle
        smoothed = if (smoothed.isNaN()) az else {
            var diff = az - smoothed
            if (diff > 180) diff -= 360
            if (diff < -180) diff += 360
            ((smoothed + diff * 0.15f) % 360f + 360f) % 360f
        }
        val now = System.currentTimeMillis()
        if (now - lastSent < 40) return
        lastSent = now
        sink?.success(mapOf("heading" to smoothed.toDouble(), "accuracy" to accuracy, "declination" to declination.toDouble()))
    }
}
