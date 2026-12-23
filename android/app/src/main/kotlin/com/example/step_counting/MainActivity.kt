package com.example.step_counting

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "step_counting/sensors"
        ).setMethodCallHandler { call, result ->
            if (call.method == "hasStepCounter") {
                val sensorManager =
                    getSystemService(Context.SENSOR_SERVICE) as SensorManager
                result.success(
                    sensorManager.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) != null
                )
            } else {
                result.notImplemented()
            }
        }
    }
}
