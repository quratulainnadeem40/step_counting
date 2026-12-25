package com.example.step_counting

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private var sensorManager: SensorManager? = null
    private var sensorListener: SensorEventListener? = null
    private var activeSensor: Sensor? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "step_counting/sensors"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasStepCounter" ->
                    result.success(sensorManager?.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) != null)
                "hasStepSensor" ->
                    result.success(
                        sensorManager?.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) != null ||
                            sensorManager?.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR) != null
                    )
                else -> result.notImplemented()
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "step_counting/sensor_events"
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                if (events == null) return
                val counter = sensorManager?.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
                val detector = sensorManager?.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR)
                activeSensor = counter ?: detector
                if (activeSensor == null) {
                    events.error("sensor_unavailable", "No Android step sensor is available", null)
                    return
                }

                var detectorCount = 0
                sensorListener = object : SensorEventListener {
                    override fun onSensorChanged(event: SensorEvent?) {
                        val value = event?.values?.firstOrNull() ?: return
                        if (activeSensor?.type == Sensor.TYPE_STEP_COUNTER) {
                            events.success(value.toLong())
                        } else {
                            detectorCount++
                            events.success(detectorCount.toLong())
                        }
                    }

                    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
                }
                if (counter == null) events.success(0L)
                sensorManager?.registerListener(
                    sensorListener,
                    activeSensor,
                    SensorManager.SENSOR_DELAY_NORMAL
                )
            }

            override fun onCancel(arguments: Any?) {
                sensorManager?.unregisterListener(sensorListener)
                sensorListener = null
                activeSensor = null
            }
        })
    }
}
