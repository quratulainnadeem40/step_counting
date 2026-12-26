package com.innovexa.example

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.hardware.Sensor
import android.hardware.SensorManager
import android.os.Build
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private var sensorManager: SensorManager? = null
    private var stepEventSink: EventChannel.EventSink? = null
    private var stepReceiverRegistered = false

    private val stepReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action != StepTrackingForegroundService.ACTION_STEP_EVENT) return
            val payload = mapOf(
                "value" to (intent.getLongExtra(StepTrackingForegroundService.EXTRA_VALUE, 0)),
                "delta" to (intent.getIntExtra(StepTrackingForegroundService.EXTRA_DELTA, -1)),
                "todaySteps" to (intent.getIntExtra(StepTrackingForegroundService.EXTRA_TODAY_STEPS, -1)),
                "hourlyJson" to (intent.getStringExtra(StepTrackingForegroundService.EXTRA_HOURLY_JSON) ?: "{}"),
                "isSnapshot" to (intent.getBooleanExtra(StepTrackingForegroundService.EXTRA_IS_SNAPSHOT, false)),
                "source" to (intent.getStringExtra(StepTrackingForegroundService.EXTRA_SOURCE) ?: "none"),
                "timestamp" to (intent.getLongExtra(StepTrackingForegroundService.EXTRA_TIMESTAMP, 0)),
                "reset" to (intent.getBooleanExtra(StepTrackingForegroundService.EXTRA_RESET, false))
            )
            stepEventSink?.success(payload)
        }
    }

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
                            sensorManager?.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR) != null ||
                            sensorManager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) != null
                    )
                "hasAccelerometer" ->
                    result.success(sensorManager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) != null)
                "startStepTracking" -> {
                    startStepService()
                    result.success(true)
                }
                "stopStepTracking" -> {
                    stopService(Intent(this, StepTrackingForegroundService::class.java))
                    result.success(true)
                }
                "sensorDiagnostics" -> result.success(sensorDiagnostics())
                "getStepSnapshot" -> result.success(StepTrackingForegroundService.readSnapshot(this))
                "isIgnoringBatteryOptimizations" -> {
                    val pm = getSystemService(Context.POWER_SERVICE) as android.os.PowerManager
                    val ignoring = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        pm.isIgnoringBatteryOptimizations(packageName)
                    } else {
                        true
                    }
                    result.success(ignoring)
                }
                "openBatteryOptimizationSettings" -> {
                    val opened = openBatteryOptimizationSettings()
                    result.success(opened)
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "step_counting/sensor_events"
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                stepEventSink = events
                registerStepReceiver()
                startStepService()
                val snapshot = StepTrackingForegroundService.readSnapshot(this@MainActivity)
                if ((snapshot["todaySteps"] as? Int ?: 0) > 0) {
                    events?.success(snapshot)
                }
            }

            override fun onCancel(arguments: Any?) {
                stepEventSink = null
                unregisterStepReceiver()
            }
        })
    }

    private fun startStepService() {
        val intent = Intent(this, StepTrackingForegroundService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    private fun registerStepReceiver() {
        if (stepReceiverRegistered) return
        val filter = IntentFilter(StepTrackingForegroundService.ACTION_STEP_EVENT)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(stepReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(stepReceiver, filter)
        }
        stepReceiverRegistered = true
    }

    private fun unregisterStepReceiver() {
        if (!stepReceiverRegistered) return
        unregisterReceiver(stepReceiver)
        stepReceiverRegistered = false
    }

    private fun openBatteryOptimizationSettings(): Boolean {
        return try {
            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                Intent(android.provider.Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
            } else {
                Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = android.net.Uri.fromParts("package", packageName, null)
                }
            }
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            true
        } catch (_: Exception) {
            try {
                val fallback = Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = android.net.Uri.fromParts("package", packageName, null)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(fallback)
                true
            } catch (_: Exception) {
                false
            }
        }
    }

    private fun sensorDiagnostics(): Map<String, Any?> {
        val manager = sensorManager ?: return emptyMap()
        val counter = manager.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        val detector = manager.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR)
        val accelerometer = manager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        return mapOf(
            "manufacturer" to android.os.Build.MANUFACTURER,
            "model" to android.os.Build.MODEL,
            "androidVersion" to android.os.Build.VERSION.RELEASE,
            "apiLevel" to android.os.Build.VERSION.SDK_INT,
            "counter" to sensorDetails(counter),
            "detector" to sensorDetails(detector),
            "accelerometer" to sensorDetails(accelerometer)
        )
    }

    private fun sensorDetails(sensor: Sensor?): Map<String, Any?>? =
        sensor?.let {
            mapOf(
                "name" to it.name,
                "vendor" to it.vendor,
                "version" to it.version,
                "reportingMode" to it.reportingMode,
                "maximumRange" to it.maximumRange,
                "minDelayUs" to it.minDelay,
                "isWakeUpSensor" to it.isWakeUpSensor
            )
        }
}
