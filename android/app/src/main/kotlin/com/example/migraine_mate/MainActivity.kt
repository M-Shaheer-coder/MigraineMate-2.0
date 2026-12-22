package com.example.migraine_mate

import android.Manifest
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import kotlin.math.sqrt

class MainActivity : FlutterFragmentActivity(), EventChannel.StreamHandler, SensorEventListener {
    private val sensors by lazy { getSystemService(SENSOR_SERVICE) as SensorManager }
    private var output: EventChannel.EventSink? = null
    private var waiting = false
    private var lastTotal: Long? = null
    private var gravity = 9.81
    private var armed = false
    private var lastPeak = 0L

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        EventChannel(engine.dartExecutor.binaryMessenger, "mate/steps").setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        stopCounting()
        output = events
        if (Build.VERSION.SDK_INT >= 29 &&
            checkSelfPermission(Manifest.permission.ACTIVITY_RECOGNITION) != PackageManager.PERMISSION_GRANTED) {
            if (!waiting) {
                waiting = true
                requestPermissions(arrayOf(Manifest.permission.ACTIVITY_RECOGNITION), 9153)
            }
        } else startCounting()
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != 9153) return
        waiting = false
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) startCounting()
        else output?.error("denied", "Allow Physical activity in Android app permissions.", null)
    }

    private fun startCounting() {
        val stream = output ?: return
        lastTotal = null
        gravity = 9.81
        armed = false
        lastPeak = 0L
        try {
            for ((type, name) in listOf(Sensor.TYPE_STEP_COUNTER to "counter",
                Sensor.TYPE_STEP_DETECTOR to "detector", Sensor.TYPE_ACCELEROMETER to "estimate")) {
                val sensor = sensors.getDefaultSensor(type) ?: continue
                if (sensors.registerListener(this, sensor, 40000)) {
                    stream.success(name)
                    return
                }
            }
            stream.error("missing", "No supported sensor found.", null)
        } catch (_: SecurityException) {
            stream.error("denied", "Physical activity permission is required.", null)
        }
    }

    override fun onSensorChanged(event: SensorEvent) {
        val stream = output ?: return
        when (event.sensor.type) {
            Sensor.TYPE_STEP_COUNTER -> {
                // Establish a fresh baseline each time the foreground session starts.
                val current = event.values[0].toLong()
                val delta = current - (lastTotal ?: current)
                lastTotal = current
                if (delta > 0) stream.success(delta)
            }
            Sensor.TYPE_STEP_DETECTOR -> stream.success(1)
            Sensor.TYPE_ACCELEROMETER -> {
                // Screen orientation independent peak estimate for phones without a pedometer.
                val v = event.values
                val magnitude = sqrt((v[0]*v[0]+v[1]*v[1]+v[2]*v[2]).toDouble())
                gravity += 0.08 * (magnitude - gravity)
                val peak = magnitude - gravity
                if (peak < 0.45) armed = true
                if (armed && peak > 2.4 && event.timestamp - lastPeak > 300_000_000L) {
                    armed = false
                    lastPeak = event.timestamp
                    stream.success(1)
                }
            }
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
    private fun stopCounting() {
        sensors.unregisterListener(this)
        output = null
    }
    override fun onCancel(arguments: Any?) = stopCounting()
    override fun onDestroy() {
        stopCounting()
        super.onDestroy()
    }
}
