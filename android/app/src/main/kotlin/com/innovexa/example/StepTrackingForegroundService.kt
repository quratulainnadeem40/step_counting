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
    private var filteredMagnitude = 0f
    private var peakDetected = false
    private var peakValue = 0f
    private var peakAt = 0L
    private var lastCandidateAt = 0L
    private var pendingSteps = 0
    private var rhythmConfirmed = false
    private var lastCandidateInterval = 0L
    private var listenerRegistered = false
    private var lastCounterAdvanceAtMs = 0L
    private var lastCounterValue = -1L
    private var lowerThreshold = 1.5f
    private var upperThreshold = 15f
    private var minimumIntervalMs = 300L
    private var maximumIntervalMs = 1200L
    private var confirmationThreshold = 5

    private val deliveryCheck = Runnable { verifyCounterDelivery() }

    override fun onCreate() {
        super.onCreate()
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        lowerThreshold = prefs.getFloat("flutter.step_accel_lower_threshold", 1.5f)
        upperThreshold = prefs.getFloat("flutter.step_accel_upper_threshold", 15f)
        minimumIntervalMs =
            prefs.getInt("flutter.step_accel_min_interval_ms", 300).toLong()
        maximumIntervalMs =
            prefs.getInt("flutter.step_accel_max_interval_ms", 1200).toLong()
        confirmationThreshold =
            prefs.getInt("flutter.step_accel_confirmation_steps", 5).coerceIn(2, 10)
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
        val counter = sensorManager.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        val detector = sensorManager.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR)
        val accelerometer = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        val linearAcceleration = sensorManager.getDefaultSensor(Sensor.TYPE_LINEAR_ACCELERATION)
        Log.i(TAG, "[SENSOR] Available sensors counter=${counter != null} detector=${detector != null} accelerometer=${accelerometer != null} linearAcceleration=${linearAcceleration != null}")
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
            Log.i(TAG, "[SENSOR] Selected sensor=TYPE_STEP_COUNTER")
            Log.i(TAG, "[SENSOR] Active counting engine=hardware_step_counter")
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
            Log.i(TAG, "[SENSOR] Selected sensor=TYPE_STEP_DETECTOR")
            Log.i(TAG, "[SENSOR] Active counting engine=hardware_step_detector")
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
            // A valid counter does not emit while stationary. If it emitted its
            // initial value but never advances while the app is active, some
            // Android devices expose a broken/non-updating counter. Fall back
            // rather than leaving tracking permanently stuck.
            if (eventCount == 0L) {
                Log.w(TAG, "STEP_COUNTER_UNRESPONSIVE source=$source eventCount=$eventCount")
                listenerRegistered = false
                registerDetector()
            } else if (
                lastCounterAdvanceAtMs > 0L &&
                android.os.SystemClock.elapsedRealtime() - lastCounterAdvanceAtMs > 20_000L
            ) {
                Log.w(
                    TAG,
                    "STEP_COUNTER_NOT_ADVANCING source=$source " +
                        "lastAdvanceMs=${android.os.SystemClock.elapsedRealtime() - lastCounterAdvanceAtMs}"
                )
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
        activeSensor = sensorManager.getDefaultSensor(Sensor.TYPE_LINEAR_ACCELERATION)
            ?: sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        source = "accelerometer"
        fallbackCount = 0
        if (activeSensor == null) {
            Log.i(TAG, "[SENSOR] Accelerometer fallback: INACTIVE")
            Log.e(TAG, "STEP_SENSOR_UNAVAILABLE")
            return
        }
        Log.i(TAG, "[SENSOR] Accelerometer fallback: ACTIVE sensor=${activeSensor?.name}")
        Log.i(TAG, "[SENSOR] Selected sensor=${activeSensor?.name}")
        Log.i(TAG, "[SENSOR] Active counting engine=accelerometer_fallback")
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
        val magnitude = if (activeSensor?.type == Sensor.TYPE_LINEAR_ACCELERATION) {
            sqrt((x * x + y * y + z * z).toDouble()).toFloat()
        } else {
            val alpha = 0.8f
            gravityX = alpha * gravityX + (1 - alpha) * x
            gravityY = alpha * gravityY + (1 - alpha) * y
            gravityZ = alpha * gravityZ + (1 - alpha) * z
            val linearX = x - gravityX
            val linearY = y - gravityY
            val linearZ = z - gravityZ
            sqrt((linearX * linearX + linearY * linearY + linearZ * linearZ).toDouble()).toFloat()
        }
        filteredMagnitude = 0.25f * magnitude + 0.75f * filteredMagnitude
        Log.v(TAG, "[STEP] Raw sensor event magnitude=$magnitude filtered=$filteredMagnitude")
        val now = SystemClockElapsedRealtimeMillis()
        if (lastCandidateAt != 0L && now - lastCandidateAt > maximumIntervalMs) {
            Log.i(TAG, "[STEP] Pending sequence discarded reason=timeout")
            pendingSteps = 0
            rhythmConfirmed = false
            lastCandidateAt = 0L
            lastCandidateInterval = 0L
        }
        if (filteredMagnitude > upperThreshold) {
            Log.i(TAG, "[STEP] Rejected movement reason=upper_threshold magnitude=$filteredMagnitude")
            resetPeak()
            return
        }

        if (!peakDetected && filteredMagnitude >= lowerThreshold) {
            peakDetected = true
            peakValue = filteredMagnitude
            peakAt = now
            Log.v(TAG, "[STEP] Detected peak=$peakValue")
            return
        }
        if (peakDetected) {
            peakValue = kotlin.math.max(peakValue, filteredMagnitude)
            if (filteredMagnitude < 0.6f) {
                val peakToValley = peakValue - filteredMagnitude
                if (peakToValley < 1.0f) {
                    Log.i(TAG, "[STEP] Rejected movement reason=peak_valley peakToValley=$peakToValley")
                    resetPeak()
                    return
                }
                validateCandidate(now)
                resetPeak()
            } else if (now - peakAt > maximumIntervalMs) {
                Log.i(TAG, "[STEP] Rejected movement reason=peak_timeout")
                resetPeak()
            }
        }
    }

    private fun resetPeak() {
        peakDetected = false
        peakValue = 0f
        peakAt = 0L
    }

    private fun validateCandidate(now: Long) {
        val interval = if (lastCandidateAt == 0L) 0L else now - lastCandidateAt
        if (lastCandidateAt != 0L &&
            (interval < minimumIntervalMs || interval > maximumIntervalMs)
        ) {
            Log.i(TAG, "[STEP] Rejected movement reason=timing intervalMs=$interval")
            pendingSteps = 0
            rhythmConfirmed = false
            lastCandidateAt = 0L
            lastCandidateInterval = 0L
            return
        }
        if (lastCandidateAt != 0L) lastCandidateInterval = interval
        lastCandidateAt = now
        Log.i(TAG, "[STEP] Candidate step intervalMs=$interval")

        if (rhythmConfirmed) {
            fallbackCount++
            broadcast(fallbackCount, false)
            Log.i(TAG, "[STEP] Confirmed step source=accelerometer count=$fallbackCount")
            return
        }

        pendingSteps++
        Log.i(TAG, "[STEP] Pending steps=$pendingSteps")
        if (pendingSteps >= confirmationThreshold) {
            fallbackCount += pendingSteps
            pendingSteps = 0
            rhythmConfirmed = true
            broadcast(fallbackCount, false)
            Log.i(
                TAG,
                "[STEP] Confirmed step source=accelerometer count=$fallbackCount pendingBuffered=$confirmationThreshold"
            )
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
