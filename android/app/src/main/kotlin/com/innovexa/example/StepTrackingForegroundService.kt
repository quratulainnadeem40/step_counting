package com.innovexa.example

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import kotlin.math.sqrt

class StepTrackingForegroundService : Service(), SensorEventListener {
    companion object {
        const val ACTION_STEP_EVENT = "com.innovexa.example.STEP_EVENT"
        const val EXTRA_VALUE = "value"
        const val EXTRA_SOURCE = "source"
        const val EXTRA_TIMESTAMP = "timestamp"
        const val EXTRA_RESET = "reset"
        private const val CHANNEL_ID = "step_tracking"
        private const val NOTIFICATION_ID = 4101
        private const val TAG = "StepSensor"
    }

    private lateinit var sensorManager: SensorManager
    private val handler = Handler(Looper.getMainLooper())
    private var activeSensor: Sensor? = null
    private var source = "none"
    private var detectorCount = 0L
    private var fallbackCount = 0L
    private var lastRaw = -1L
    private var lastEventElapsedNs = 0L
    private var eventCount = 0L
    private var gravityX = 0f
    private var gravityY = 0f
    private var gravityZ = 9.81f
    private var lastPeakAt = 0L
    private var aboveThreshold = false
    private var listenerRegistered = false
    private var lastCounterAdvanceAtMs = 0L
    private var lastCounterValue = -1L

    private val deliveryCheck = Runnable { verifyCounterDelivery() }

    override fun onCreate() {
        super.onCreate()
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        startAsForeground()
        selectAndRegisterSensor()
        return START_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(deliveryCheck)
        sensorManager.unregisterListener(this)
        listenerRegistered = false
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun startAsForeground() {
        val notification = buildNotification()
        if (Build.VERSION.SDK_INT >= 29) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                if (Build.VERSION.SDK_INT >= 34) ServiceInfo.FOREGROUND_SERVICE_TYPE_HEALTH else 0
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(NotificationManager::class.java)
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Step tracking",
                NotificationManager.IMPORTANCE_LOW
            )
            channel.description = "Keeps daily step tracking active"
            manager.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification =
        NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.mipmap.sym_def_app_icon)
            .setContentTitle("StepTrack")
            .setContentText("Daily step tracking is active")
            .setOngoing(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .build()

    private fun selectAndRegisterSensor() {
        if (listenerRegistered) return
        if (Build.VERSION.SDK_INT >= 29 &&
            ContextCompat.checkSelfPermission(this, android.Manifest.permission.ACTIVITY_RECOGNITION)
            != PackageManager.PERMISSION_GRANTED
        ) {
            Log.w(TAG, "STEP_SENSOR_PERMISSION_DENIED using_accelerometer_fallback")
            registerAccelerometerFallback()
            return
        }

        activeSensor = sensorManager.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        source = if (activeSensor != null) "counter" else ""

        if (activeSensor != null) {
            eventCount = 0
            val success = sensorManager.registerListener(
                this,
                activeSensor,
                SensorManager.SENSOR_DELAY_FASTEST
            )
            listenerRegistered = success
            Log.i(TAG, "STEP_SENSOR_REGISTERED source=$source success=$success")
            if (success) handler.postDelayed(deliveryCheck, 8000)
            else registerDetector()
            return
        }
        registerDetector()
    }

    private fun registerDetector() {
        sensorManager.unregisterListener(this)
        listenerRegistered = false
        activeSensor = sensorManager.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR)
        source = if (activeSensor != null) "detector" else ""
        eventCount = 0
        if (activeSensor != null) {
            detectorCount = 0
            val success = sensorManager.registerListener(
                this,
                activeSensor,
                SensorManager.SENSOR_DELAY_FASTEST
            )
            listenerRegistered = success
            Log.i(TAG, "STEP_SENSOR_REGISTERED source=$source success=$success")
            if (success) handler.postDelayed(deliveryCheck, 8000)
            else registerAccelerometerFallback()
            return
        }
        registerAccelerometerFallback()
    }

    private fun verifyCounterDelivery() {
        if (source == "counter") {
            val now = android.os.SystemClock.elapsedRealtime()
            val stalled = eventCount == 0L ||

                (lastCounterAdvanceAtMs > 0L && now - lastCounterAdvanceAtMs > 8000L)
            if (stalled) {
                Log.w(TAG, "STEP_COUNTER_UNRESPONSIVE source=$source eventCount=$eventCount")
                listenerRegistered = false
                registerDetector()
            } else {
                handler.postDelayed(deliveryCheck, 8000)
            }
        } else if (eventCount == 0L) {
            Log.w(TAG, "STEP_SENSOR_EVENT_NOT_RECEIVED source=$source")
            when (source) {
                "detector" -> {
                    listenerRegistered = false
                    registerAccelerometerFallback()
                }
            }
        }
    }

    private fun registerAccelerometerFallback() {
        sensorManager.unregisterListener(this)
        listenerRegistered = false
        activeSensor = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        source = "accelerometer"
        fallbackCount = 0
        if (activeSensor == null) {
            Log.e(TAG, "STEP_SENSOR_UNAVAILABLE")
            return
        }
        val success = sensorManager.registerListener(
            this,
            activeSensor,
            SensorManager.SENSOR_DELAY_GAME
        )
        listenerRegistered = success
        Log.i(TAG, "STEP_SENSOR_REGISTERED source=$source success=$success")
    }

    override fun onSensorChanged(event: SensorEvent) {
        val timestampNs = event.timestamp
        if (timestampNs <= 0L) return
        if (lastEventElapsedNs != 0L) {
            val intervalMs = (timestampNs - lastEventElapsedNs) / 1_000_000L
            if (intervalMs > 2000) Log.w(TAG, "STEP_SENSOR_EVENT_DELAYED source=$source intervalMs=$intervalMs")
        }
        lastEventElapsedNs = timestampNs

        when (source) {
            "counter" -> {
                val raw = event.values.firstOrNull()?.toLong() ?: return
                val reset = lastRaw >= 0 && raw < lastRaw
                if (reset) Log.i(TAG, "STEP_SENSOR_BASELINE_RESET")
                if (raw != lastCounterValue) {
                    lastCounterValue = raw
                    lastCounterAdvanceAtMs = android.os.SystemClock.elapsedRealtime()
                }
                lastRaw = raw
                eventCount++
                handler.removeCallbacks(deliveryCheck)
                handler.postDelayed(deliveryCheck, 8000)
                broadcast(raw, reset)
            }
            "detector" -> {
                detectorCount++
                eventCount++
                handler.removeCallbacks(deliveryCheck)
                handler.postDelayed(deliveryCheck, 8000)
                broadcast(detectorCount, false)
            }
            "accelerometer" -> detectAccelerometerStep(event)
        }
    }

    private fun detectAccelerometerStep(event: SensorEvent) {
        val x = event.values.getOrNull(0) ?: 0f
        val y = event.values.getOrNull(1) ?: 0f
        val z = event.values.getOrNull(2) ?: 0f
        val alpha = 0.8f
        gravityX = alpha * gravityX + (1 - alpha) * x
        gravityY = alpha * gravityY + (1 - alpha) * y
        gravityZ = alpha * gravityZ + (1 - alpha) * z
        val linearX = x - gravityX
        val linearY = y - gravityY
        val linearZ = z - gravityZ
        val magnitude = sqrt((linearX * linearX + linearY * linearY + linearZ * linearZ).toDouble()).toFloat()
        val now = SystemClockElapsedRealtimeMillis()
        val adaptiveThreshold = 1.8f
        if (magnitude > adaptiveThreshold && !aboveThreshold && now - lastPeakAt >= 300) {
            aboveThreshold = true
            if (lastPeakAt == 0L || now - lastPeakAt in 300..2000) {
                fallbackCount++
                broadcast(fallbackCount, false)
            }
            lastPeakAt = now
        } else if (magnitude < 0.9f) {
            aboveThreshold = false
        }
    }

    private fun SystemClockElapsedRealtimeMillis(): Long =
        android.os.SystemClock.elapsedRealtime()

    private fun broadcast(value: Long, reset: Boolean) {
        Log.i(TAG, "STEP_SENSOR_EVENT_RECEIVED source=$source value=$value timestamp=${System.nanoTime()} reset=$reset")
        val intent = Intent(ACTION_STEP_EVENT).setPackage(packageName)
        intent.putExtra(EXTRA_VALUE, value)
        intent.putExtra(EXTRA_SOURCE, source)
        intent.putExtra(EXTRA_TIMESTAMP, System.nanoTime())
        intent.putExtra(EXTRA_RESET, reset)
        sendBroadcast(intent)
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
        Log.i(TAG, "STEP_SENSOR_ACCURACY source=$source accuracy=$accuracy")
    }
}
