package com.innovexa.example

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.IBinder
import android.os.SystemClock
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.max
import kotlin.math.sqrt

class StepTrackingForegroundService : Service(), SensorEventListener {
    companion object {
        const val ACTION_STEP_EVENT = "com.innovexa.example.STEP_EVENT"
        const val EXTRA_VALUE = "value"
        const val EXTRA_DELTA = "delta"
        const val EXTRA_TODAY_STEPS = "todaySteps"
        const val EXTRA_HOURLY_JSON = "hourlyJson"
        const val EXTRA_IS_SNAPSHOT = "isSnapshot"
        const val EXTRA_SOURCE = "source"
        const val EXTRA_TIMESTAMP = "timestamp"
        const val EXTRA_RESET = "reset"

        const val NATIVE_PREFS_NAME = "StepTrackingNativeState"
        const val KEY_DATE = "native_step_date"
        const val KEY_TODAY_STEPS = "native_step_today"
        const val KEY_LAST_RAW = "native_step_raw"
        const val KEY_BASELINE = "native_step_baseline"
        const val KEY_SOURCE = "native_step_source"
        const val KEY_HOURLY = "native_step_hourly"

        private const val CHANNEL_ID = "step_tracking"
        private const val NOTIFICATION_ID = 4101
        private const val TAG = "StepSensor"

        fun todayDateKey(): String =
            SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

        fun readSnapshot(context: Context): Map<String, Any> {
            val prefs = context.getSharedPreferences(NATIVE_PREFS_NAME, Context.MODE_PRIVATE)
            val today = todayDateKey()
            val storedDate = prefs.getString(KEY_DATE, "") ?: ""
            if (storedDate != today) {
                return mapOf(
                    "date" to today,
                    "todaySteps" to 0,
                    "hourlyJson" to "{}",
                    "source" to (prefs.getString(KEY_SOURCE, "none") ?: "none"),
                    "isSnapshot" to true
                )
            }
            return mapOf(
                "date" to storedDate,
                "todaySteps" to prefs.getInt(KEY_TODAY_STEPS, 0),
                "hourlyJson" to (prefs.getString(KEY_HOURLY, "{}") ?: "{}"),
                "source" to (prefs.getString(KEY_SOURCE, "none") ?: "none"),
                "isSnapshot" to true
            )
        }
    }

    private lateinit var sensorManager: SensorManager
    private lateinit var nativePrefs: SharedPreferences
    private var activeSensor: Sensor? = null
    private var detectorSensor: Sensor? = null
    private var source = "none"
    private var counterHasEmitted = false
    private var bridgedStepsSinceCounter = 0
    private var detectorCount = 0L
    private var fallbackCount = 0L
    private var lastRaw = -1L
    private var lastCounterEventAtMs = 0L
    private var lastEventElapsedNs = 0L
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
    private var listenerRegistered = false
    private var lowerThreshold = 1.5f
    private var upperThreshold = 13.5f
    private var minimumIntervalMs = 300L
    private var maximumIntervalMs = 1200L
    private var confirmationThreshold = 4

    // Persisted native daily state
    private var storedDate = ""
    private var todaySteps = 0
    private var baseline = -1L
    private val hourlySteps = mutableMapOf<Int, Int>()

    override fun onCreate() {
        super.onCreate()
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        nativePrefs = getSharedPreferences(NATIVE_PREFS_NAME, Context.MODE_PRIVATE)
        loadNativeState()

        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        lowerThreshold = prefs.getFloat("flutter.step_accel_lower_threshold", 1.5f)
        upperThreshold = prefs.getFloat("flutter.step_accel_upper_threshold", 13.5f)
        minimumIntervalMs =
            prefs.getInt("flutter.step_accel_min_interval_ms", 300).toLong()
        maximumIntervalMs =
            prefs.getInt("flutter.step_accel_max_interval_ms", 1200).toLong()
        confirmationThreshold =
            prefs.getInt("flutter.step_accel_confirmation_steps", 4).coerceIn(2, 10)
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        loadNativeState()
        startAsForeground()
        updateNotification()
        selectAndRegisterSensor()
        return START_STICKY
    }

    override fun onDestroy() {
        sensorManager.unregisterListener(this)
        listenerRegistered = false
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun loadNativeState() {
        val today = todayDateKey()
        storedDate = nativePrefs.getString(KEY_DATE, "") ?: ""
        lastRaw = nativePrefs.getLong(KEY_LAST_RAW, -1L)
        baseline = nativePrefs.getLong(KEY_BASELINE, -1L)
        todaySteps = nativePrefs.getInt(KEY_TODAY_STEPS, 0)
        hourlySteps.clear()
        val rawHourly = nativePrefs.getString(KEY_HOURLY, null)
        if (!rawHourly.isNullOrEmpty()) {
            try {
                val json = JSONObject(rawHourly)
                val keys = json.keys()
                while (keys.hasNext()) {
                    val key = keys.next()
                    hourlySteps[key.toInt()] = json.getInt(key)
                }
            } catch (e: Exception) {
                Log.w(TAG, "Failed to parse native hourly steps: ${e.message}")
            }
        }
        if (storedDate != today) {
            storedDate = today
            baseline = if (lastRaw >= 0L) lastRaw else -1L
            todaySteps = 0
            hourlySteps.clear()
            saveNativeState()
        }
    }

    private fun saveNativeState() {
        val hourlyJson = JSONObject()
        for ((hour, count) in hourlySteps) {
            hourlyJson.put(hour.toString(), count)
        }
        nativePrefs.edit()
            .putString(KEY_DATE, storedDate)
            .putInt(KEY_TODAY_STEPS, todaySteps)
            .putLong(KEY_LAST_RAW, lastRaw)
            .putLong(KEY_BASELINE, baseline)
            .putString(KEY_SOURCE, source)
            .putString(KEY_HOURLY, hourlyJson.toString())
            .apply()
    }

    private fun hourlyJsonString(): String {
        val hourlyJson = JSONObject()
        for ((hour, count) in hourlySteps) {
            hourlyJson.put(hour.toString(), count)
        }
        return hourlyJson.toString()
    }

    private fun currentHour(): Int =
        java.util.Calendar.getInstance().get(java.util.Calendar.HOUR_OF_DAY)

    private fun startAsForeground() {
        val notification = buildNotification()
        try {
            if (Build.VERSION.SDK_INT >= 29) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    if (Build.VERSION.SDK_INT >= 34) ServiceInfo.FOREGROUND_SERVICE_TYPE_HEALTH else 0
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to start foreground service: ${e.message}")
            stopSelf()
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

    private fun buildNotification(): Notification {
        val launchIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val contentIntent = PendingIntent.getActivity(this, 0, launchIntent, pendingFlags)
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.mipmap.sym_def_app_icon)
            .setContentTitle("StepTrack")
            .setContentText("$todaySteps steps today • Tap to open")
            .setContentIntent(contentIntent)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .build()
    }

    private fun updateNotification() {
        val manager = getSystemService(NotificationManager::class.java)
        manager?.notify(NOTIFICATION_ID, buildNotification())
    }

    private fun selectAndRegisterSensor() {
        if (listenerRegistered) return
        val counter = sensorManager.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        val detector = sensorManager.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR)
        val accelerometer = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        val linearAcceleration = sensorManager.getDefaultSensor(Sensor.TYPE_LINEAR_ACCELERATION)
        Log.i(
            TAG,
            "[SENSOR] Available sensors counter=${counter != null} detector=${detector != null} " +
                "accelerometer=${accelerometer != null} linearAcceleration=${linearAcceleration != null}"
        )

        if (Build.VERSION.SDK_INT >= 29 &&
            ContextCompat.checkSelfPermission(this, android.Manifest.permission.ACTIVITY_RECOGNITION)
            != PackageManager.PERMISSION_GRANTED
        ) {
            Log.w(TAG, "STEP_SENSOR_PERMISSION_DENIED waiting_for_permission")
            return
        }

        // Priority 1: Hardware cumulative TYPE_STEP_COUNTER.
        // Also register TYPE_STEP_DETECTOR (if available) as an instant bridge
        // until TYPE_STEP_COUNTER emits its first event (some MTK/OEM hubs
        // buffer the first ~8-12 steps before flushing TYPE_STEP_COUNTER).
        if (counter != null) {
            activeSensor = counter
            source = "counter"
            counterHasEmitted = false
            bridgedStepsSinceCounter = 0
            val success = sensorManager.registerListener(
                this,
                activeSensor,
                SensorManager.SENSOR_DELAY_FASTEST,
                0
            )
            listenerRegistered = success
            Log.i(TAG, "STEP_SENSOR_REGISTERED source=$source success=$success")
            if (success) {
                if (detector != null) {
                    detectorSensor = detector
                    sensorManager.registerListener(
                        this,
                        detector,
                        SensorManager.SENSOR_DELAY_FASTEST,
                        0
                    )
                    Log.i(TAG, "STEP_SENSOR_BRIDGE_REGISTERED source=detector")
                }
                return
            }
        }

        registerDetector()
    }

    private fun registerDetector() {
        sensorManager.unregisterListener(this)
        listenerRegistered = false
        val detector = sensorManager.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR)
        if (detector != null) {
            activeSensor = detector
            source = "detector"
            detectorCount = 0
            val success = sensorManager.registerListener(
                this,
                activeSensor,
                SensorManager.SENSOR_DELAY_NORMAL
            )
            listenerRegistered = success
            Log.i(TAG, "STEP_SENSOR_REGISTERED source=$source success=$success")
            if (success) return
        }
        registerAccelerometerFallback()
    }

    private fun registerAccelerometerFallback() {
        sensorManager.unregisterListener(this)
        listenerRegistered = false
        activeSensor = sensorManager.getDefaultSensor(Sensor.TYPE_LINEAR_ACCELERATION)
            ?: sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        source = "accelerometer"
        fallbackCount = 0
        if (activeSensor == null) {
            Log.e(TAG, "STEP_SENSOR_UNAVAILABLE")
            return
        }
        Log.i(TAG, "[SENSOR] Accelerometer fallback: ACTIVE sensor=${activeSensor?.name}")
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
        lastEventElapsedNs = timestampNs

        when (event.sensor.type) {
            Sensor.TYPE_STEP_COUNTER -> {
                if (!counterHasEmitted) {
                    counterHasEmitted = true
                    detectorSensor?.let {
                        sensorManager.unregisterListener(this, it)
                        detectorSensor = null
                        Log.i(TAG, "STEP_SENSOR_BRIDGE_UNREGISTERED counter_active")
                    }
                }
                val raw = event.values.firstOrNull()?.toLong() ?: return
                handleCounterEvent(raw)
            }
            Sensor.TYPE_STEP_DETECTOR -> {
                if (source == "counter" && counterHasEmitted) return
                detectorCount++
                if (source == "counter") {
                    bridgedStepsSinceCounter++
                }
                handleDeltaEvent(1, detectorCount, eventSource = "detector")
            }
            Sensor.TYPE_LINEAR_ACCELERATION,
            Sensor.TYPE_ACCELEROMETER -> detectAccelerometerStep(event)
        }
    }

    private fun handleCounterEvent(raw: Long) {
        val today = todayDateKey()
        val previousRaw = lastRaw
        var delta = 0
        val reset = previousRaw >= 0L && raw < previousRaw

        if (storedDate != today) {
            storedDate = today
            hourlySteps.clear()
            if (previousRaw >= 0L && raw >= previousRaw) {
                baseline = previousRaw
                delta = (raw - previousRaw).toInt().coerceAtLeast(0)
                todaySteps = delta
            } else {
                baseline = raw
                todaySteps = 0
            }
        } else if (previousRaw < 0L) {
            baseline = raw - todaySteps
            todaySteps = (raw - baseline).toInt().coerceIn(0, 999_999_999)
            // Keep any steps already bridged by TYPE_STEP_DETECTOR before the
            // first counter event without double-counting them.
            delta = 0
            bridgedStepsSinceCounter = 0
        } else if (reset) {
            Log.i(TAG, "STEP_SENSOR_BASELINE_RESET")
            baseline = raw - todaySteps
            bridgedStepsSinceCounter = 0
        } else {
            val nowMs = SystemClock.elapsedRealtime()
            val rawDelta = (raw - previousRaw).toInt().coerceAtLeast(0)
            val elapsedSec = if (lastCounterEventAtMs > 0L) {
                ((nowMs - lastCounterEventAtMs) / 1000.0).coerceAtLeast(0.5)
            } else {
                0.0
            }
            val isUnrealisticSpike =
                lastCounterEventAtMs > 0L && elapsedSec >= 2.0 && (rawDelta / elapsedSec) > 5.0

            if (isUnrealisticSpike) {
                Log.w(TAG, "STEP_SPIKE_REJECTED rawDelta=$rawDelta elapsedSec=$elapsedSec")
                delta = 0
                bridgedStepsSinceCounter = 0
                baseline = raw - todaySteps
            } else {
                delta = (rawDelta - bridgedStepsSinceCounter).coerceAtLeast(0)
                bridgedStepsSinceCounter = 0
                val counterToday = (raw - baseline).toInt().coerceIn(0, 999_999_999)
                if (counterToday >= todaySteps) {
                    todaySteps = counterToday
                } else {
                    baseline = raw - todaySteps
                }
            }
        }

        lastCounterEventAtMs = SystemClock.elapsedRealtime()
        lastRaw = raw
        if (delta > 0) {
            val hour = currentHour()
            hourlySteps[hour] = (hourlySteps[hour] ?: 0) + delta
        }
        saveNativeState()
        updateNotification()
        broadcast(value = raw, delta = delta, reset = reset, eventSource = "counter")
    }

    private fun handleDeltaEvent(
        delta: Int,
        rawCounterValue: Long,
        eventSource: String = source,
    ) {
        val today = todayDateKey()
        if (storedDate != today) {
            storedDate = today
            hourlySteps.clear()
            todaySteps = 0
        }
        if (delta > 0) {
            todaySteps = (todaySteps + delta).coerceIn(0, 999_999_999)
            val hour = currentHour()
            hourlySteps[hour] = (hourlySteps[hour] ?: 0) + delta
        }
        saveNativeState()
        if (delta > 0) {
            updateNotification()
        }
        broadcast(
            value = rawCounterValue,
            delta = delta,
            reset = false,
            eventSource = eventSource,
        )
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
        val now = SystemClock.elapsedRealtime()
        if (lastCandidateAt != 0L && now - lastCandidateAt > maximumIntervalMs) {
            pendingSteps = 0
            rhythmConfirmed = false
            lastCandidateAt = 0L
        }
        if (filteredMagnitude > upperThreshold) {
            resetPeak()
            return
        }

        if (!peakDetected && filteredMagnitude >= lowerThreshold) {
            peakDetected = true
            peakValue = filteredMagnitude
            peakAt = now
            return
        }
        if (peakDetected) {
            peakValue = max(peakValue, filteredMagnitude)
            if (filteredMagnitude < 0.6f) {
                val peakToValley = peakValue - filteredMagnitude
                if (peakToValley < 1.2f) {
                    resetPeak()
                    return
                }
                validateCandidate(now)
                resetPeak()
            } else if (now - peakAt > maximumIntervalMs) {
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
            pendingSteps = 0
            rhythmConfirmed = false
            lastCandidateAt = 0L
            return
        }
        lastCandidateAt = now

        if (rhythmConfirmed) {
            fallbackCount++
            handleDeltaEvent(1, fallbackCount)
            return
        }

        pendingSteps++
        if (pendingSteps >= confirmationThreshold) {
            val confirmed = pendingSteps
            fallbackCount += confirmed
            pendingSteps = 0
            rhythmConfirmed = true
            handleDeltaEvent(confirmed, fallbackCount)
        }
    }

    private fun broadcast(
        value: Long,
        delta: Int,
        reset: Boolean,
        eventSource: String = source,
    ) {
        val intent = Intent(ACTION_STEP_EVENT).setPackage(packageName)
        intent.putExtra(EXTRA_VALUE, value)
        intent.putExtra(EXTRA_DELTA, delta)
        intent.putExtra(EXTRA_TODAY_STEPS, todaySteps)
        intent.putExtra(EXTRA_HOURLY_JSON, hourlyJsonString())
        intent.putExtra(EXTRA_IS_SNAPSHOT, false)
        intent.putExtra(EXTRA_SOURCE, eventSource)
        intent.putExtra(EXTRA_TIMESTAMP, System.nanoTime())
        intent.putExtra(EXTRA_RESET, reset)
        sendBroadcast(intent)
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
        Log.i(TAG, "STEP_SENSOR_ACCURACY source=$source accuracy=$accuracy")
    }
}
