import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/services/activity_repository.dart';

enum StepTrackingStatus {
  initializing,
  connected,
  permissionRequired,
  permissionDenied,
  sensorUnavailable,
  error,
}

class StepTrackingState {
  const StepTrackingState({
    required this.steps,
    required this.status,
    this.message,
    this.hourlySteps = const {},
  });

  final int steps;
  final StepTrackingStatus status;
  final String? message;
  final Map<int, int> hourlySteps;
}

class StepTrackingService {
  static final StepTrackingService instance = StepTrackingService();

  StepTrackingService({
    Future<PermissionStatus> Function()? permissionStatus,
    Future<PermissionStatus> Function()? requestPermission,
    Future<bool> Function()? hasStepCounter,
    Future<bool> Function()? hasAccelerometer,
    Stream<dynamic> Function()? stepCountStream,
    Duration sensorTimeout = const Duration(seconds: 8),
    this.isWeb = kIsWeb,
  }) : _permissionStatus =
           permissionStatus ?? (() => Permission.activityRecognition.status),
       _requestPermission =
           requestPermission ??
           (() => Permission.activityRecognition.request()),
       _hasStepCounter = hasStepCounter ?? StepTrackingService.hasStepSensor,
       _hasAccelerometer =
           hasAccelerometer ?? StepTrackingService.hasAccelerometer,
       _stepCountStream = stepCountStream ?? _androidStepCountStream,
       _sensorTimeoutDuration = sensorTimeout;

  final _controller = StreamController<StepTrackingState>.broadcast();
  final Future<PermissionStatus> Function() _permissionStatus;
  final Future<PermissionStatus> Function() _requestPermission;
  final Future<bool> Function() _hasStepCounter;
  // ignore: unused_field
  final Future<bool> Function() _hasAccelerometer;
  final Stream<dynamic> Function() _stepCountStream;
  final Duration _sensorTimeoutDuration;
  final bool isWeb;
  StreamSubscription<dynamic>? _subscription;
  Timer? _sensorTimeout;
  Timer? _retryTimer;
  Timer? _persistenceTimer;
  SharedPreferences? _prefs;
  final _activityRepository = ActivityRepository();
  int _storedRaw = -1;
  int _baseline = -1;
  int _todaySteps = 0;
  final Map<int, int> _hourlySteps = {};
  String _storedDate = '';
  String _storedSource = '';
  bool _startInProgress = false;
  bool _hasReceivedSensorEvent = false;
  Future<void> _eventQueue = Future<void>.value();
  bool _disposed = false;
  StepTrackingState _currentState = const StepTrackingState(
    steps: 0,
    status: StepTrackingStatus.initializing,
  );

  Stream<StepTrackingState> get stream => _controller.stream;
  StepTrackingState get currentState => _currentState;

  void _emit(StepTrackingState state) {
    _currentState = state;
    if (!_controller.isClosed) {
      _controller.add(state);
    }
  }

  Future<void> start() async {
    if (_disposed || _startInProgress) return;
    if (_subscription != null) {
      final today = _dateKey(DateTime.now());
      if (_prefs != null && _storedDate.isNotEmpty && _storedDate != today) {
        _storedDate = today;
        _baseline = _storedRaw >= 0 ? _storedRaw : -1;
        _todaySteps = 0;
        _hourlySteps.clear();
        await _saveStoredData();
        _emit(
          StepTrackingState(
            steps: 0,
            status: _currentState.status,
            message: _currentState.message,
            hourlySteps: const {},
          ),
        );
        return;
      }
      _emit(_currentState);
      return;
    }
    _startInProgress = true;
    _retryTimer?.cancel();
    await _eventQueue;
    _hasReceivedSensorEvent = false;
    _emit(
      StepTrackingState(
        steps: _todaySteps,
        status: StepTrackingStatus.initializing,
      ),
    );

    try {
      if (isWeb) {
        _emitSensorUnavailable(
          'Step sensing is not supported in this browser. Use the Android app for live step tracking.',
        );
        return;
      }

      final permission = await _permissionStatus();
      if (permission.isPermanentlyDenied || permission.isRestricted) {
        _emit(
          StepTrackingState(
            steps: _todaySteps,
            status: StepTrackingStatus.permissionDenied,
            message: 'Physical activity permission is required to read your Android step sensor.',
          ),
        );
        return;
      }

      if (!permission.isGranted &&
          !permission.isPermanentlyDenied &&
          !permission.isRestricted) {
        _emit(
          StepTrackingState(
            steps: _todaySteps,
            status: StepTrackingStatus.permissionRequired,
            message: 'Allow physical activity access to read your Android step sensor.',
          ),
        );
        final requested = await _requestPermission();
        if (!requested.isGranted) {
          _emit(
            StepTrackingState(
              steps: _todaySteps,
              status: StepTrackingStatus.permissionDenied,
              message: requested.isPermanentlyDenied
                  ? 'Physical activity permission was denied. Enable it in Android settings.'
                  : 'Physical activity permission is required to read your Android step sensor.',
            ),
          );
          return;
        }
      }

      _prefs ??= await SharedPreferences.getInstance();
      await _loadStoredData();
      if (!await _hasStepCounter()) {
        _emitSensorUnavailable(
          'This device does not provide a compatible Android step sensor or accelerometer.',
        );
        return;
      }
      _emit(
        StepTrackingState(
          steps: _todaySteps,
          status: StepTrackingStatus.initializing,
        ),
      );

      await _subscription?.cancel();
      _sensorTimeout?.cancel();
      _subscription = _stepCountStream().listen(
        _onStepCount,
        onError: _onError,
        onDone: _onDone,
      );
      // TYPE_STEP_COUNTER may not emit while the device is stationary.
      // Stream registration is sufficient to leave initializing; hardware
      // events will replace this state as soon as they arrive.
      _emit(
        StepTrackingState(
          steps: _todaySteps,
          status: StepTrackingStatus.connected,
          message: 'Sensor registered. Waiting for the first hardware event.',
          hourlySteps: Map.unmodifiable(_hourlySteps),
        ),
      );
      _sensorTimeout = Timer(_sensorTimeoutDuration, () {
        debugPrint(
          'Step sensor registered; no hardware event received within '
          '${_sensorTimeoutDuration.inMilliseconds}ms.',
        );
      });
    } on Object catch (error) {
      _sensorTimeout?.cancel();
      _emit(
        StepTrackingState(
          steps: _todaySteps,
          status: StepTrackingStatus.error,
          message: 'Step tracking could not start: $error',
        ),
      );
    } finally {
      _startInProgress = false;
    }
  }

  void _emitSensorUnavailable(String message) {
    _sensorTimeout?.cancel();
    _emit(
      StepTrackingState(
        steps: _todaySteps,
        status: StepTrackingStatus.sensorUnavailable,
        message: message,
      ),
    );
  }

  Future<void> _loadStoredData() async {
    final today = _dateKey(DateTime.now());
    _storedDate = _prefs!.getString('step_tracking_date') ?? '';
    _storedRaw = _prefs!.getInt('step_tracking_raw') ?? -1;
    _baseline = _prefs!.getInt('step_tracking_baseline') ?? -1;
    _todaySteps = _prefs!.getInt('step_tracking_today') ?? 0;
    _storedSource = _prefs!.getString('step_tracking_source') ?? '';
    _hourlySteps.clear();
    final rawHourly = _prefs!.getString('step_tracking_hourly');
    if (rawHourly != null) {
      final decoded = jsonDecode(rawHourly) as Map<String, Object?>;
      for (final entry in decoded.entries) {
        _hourlySteps[int.parse(entry.key)] = entry.value as int;
      }
    }

    if (_storedDate != today) {
      // Keep the last cumulative hardware reading as the midnight boundary.
      // The next TYPE_STEP_COUNTER value can then contribute only its delta
      // since the last reading, instead of losing the first step of the day.
      _storedDate = today;
      _baseline = _storedRaw >= 0 ? _storedRaw : -1;
      _todaySteps = 0;
      _hourlySteps.clear();
      await _saveStoredData();
    }
  }

  void _onStepCount(dynamic event) {
    // Stream callbacks are serialized so rapid sensor events cannot race
    // persistence or overwrite a newer cumulative reading with an older one.
    _eventQueue = _eventQueue
        .then((_) => _processNativeEvent(event))
        .catchError((Object error) {
          _emitTrackingError('Step data could not be processed: $error');
        });
  }

  Future<void> _processNativeEvent(dynamic event) async {
    if (event is num) {
      await _processStepCount(event.toInt(), 'counter');
      return;
    }
    if (event is Map) {
      if (event['isSnapshot'] == true) {
        await _applyNativeSnapshot(event);
        return;
      }
      final value = event['value'];
      final source = event['source'];
      final delta = event['delta'];
      final nativeToday = event['todaySteps'];
      final hourlyJson = event['hourlyJson'];
      final resolvedSource = source is String ? source : 'counter';

      if ((resolvedSource == 'detector' || resolvedSource == 'accelerometer') &&
          delta is num &&
          delta.toInt() >= 0) {
        await _processDeltaEvent(
          delta: delta.toInt(),
          rawValue: value is num ? value.toInt() : 0,
          source: resolvedSource,
          nativeToday: nativeToday is num ? nativeToday.toInt() : null,
          hourlyJson: hourlyJson is String ? hourlyJson : null,
        );
        return;
      }

      if (value is num) {
        await _processStepCount(
          value.toInt(),
          resolvedSource,
          nativeToday: nativeToday is num ? nativeToday.toInt() : null,
          hourlyJson: hourlyJson is String ? hourlyJson : null,
        );
      }
    }
  }

  Map<int, int>? _decodeHourlyJson(String? rawHourly) {
    if (rawHourly == null || rawHourly.isEmpty) return null;
    try {
      final decoded = jsonDecode(rawHourly) as Map<String, Object?>;
      return {
        for (final entry in decoded.entries)
          int.parse(entry.key): (entry.value as num).toInt(),
      };
    } on Object {
      return null;
    }
  }

  Future<void> _applyNativeSnapshot(Map<dynamic, dynamic> event) async {
    final now = DateTime.now();
    final today = _dateKey(now);
    final snapshotDate = event['date'] as String?;
    if (snapshotDate != null && snapshotDate != today) return;

    final nativeToday = (event['todaySteps'] as num?)?.toInt() ?? 0;
    final nativeHourly = _decodeHourlyJson(event['hourlyJson'] as String?);
    if (_storedDate != today) {
      _storedDate = today;
      _todaySteps = 0;
      _hourlySteps.clear();
    }
    if (nativeToday > _todaySteps) {
      _todaySteps = nativeToday;
      if (nativeHourly != null && nativeHourly.isNotEmpty) {
        _hourlySteps
          ..clear()
          ..addAll(nativeHourly);
      }
      _schedulePersistence();
      _emit(
        StepTrackingState(
          steps: _todaySteps,
          status: StepTrackingStatus.connected,
          hourlySteps: Map.unmodifiable(_hourlySteps),
        ),
      );
    }
  }

  Future<void> _processDeltaEvent({
    required int delta,
    required int rawValue,
    required String source,
    int? nativeToday,
    String? hourlyJson,
  }) async {
    try {
      _sensorTimeout?.cancel();
      final now = DateTime.now();
      final today = _dateKey(now);
      if (_storedDate != today) {
        _storedDate = today;
        _hourlySteps.clear();
        _todaySteps = 0;
      }

      if (nativeToday != null && nativeToday > _todaySteps + delta) {
        _todaySteps = nativeToday.clamp(0, 999999999);
        final nativeHourly = _decodeHourlyJson(hourlyJson);
        if (nativeHourly != null && nativeHourly.isNotEmpty) {
          _hourlySteps
            ..clear()
            ..addAll(nativeHourly);
        }
      } else {
        _todaySteps = (_todaySteps + delta).clamp(0, 999999999);
        if (delta > 0) {
          _hourlySteps[now.hour] = (_hourlySteps[now.hour] ?? 0) + delta;
        }
      }

      _baseline = 0;
      _storedRaw = rawValue;
      _storedSource = source;

      final isFirstEvent = !_hasReceivedSensorEvent;
      _hasReceivedSensorEvent = true;
      if (delta == 0 && !isFirstEvent) return;

      _schedulePersistence();
      _emit(
        StepTrackingState(
          steps: _todaySteps,
          status: StepTrackingStatus.connected,
          hourlySteps: Map.unmodifiable(_hourlySteps),
        ),
      );
    } on Object catch (error) {
      _emitTrackingError('Step data could not be saved: $error');
    }
  }

  Future<void> _processStepCount(
    int event,
    String source, {
    int? nativeToday,
    String? hourlyJson,
  }) async {
    try {
      _sensorTimeout?.cancel();
      final now = DateTime.now();
      final today = _dateKey(now);
      final previousRaw = _storedRaw;
      var delta = 0;

      if (_storedDate != today) {
        _storedDate = today;
        _hourlySteps.clear();
        if (source == 'detector' || source == 'accelerometer') {
          delta =
              _storedSource == source &&
                  previousRaw >= 0 &&
                  event >= previousRaw
              ? event - previousRaw
              : event;
          _todaySteps = delta.clamp(0, 999999999);
          _baseline = 0;
        } else if (previousRaw >= 0 && event >= previousRaw) {
          // The hardware counter is cumulative since boot. Preserve the delta
          // since the last saved event when the calendar day rolls over.
          _baseline = previousRaw;
          delta = event - previousRaw;
          _todaySteps = delta;
        } else {
          _baseline = event;
          _todaySteps = 0;
        }
      } else if (source == 'detector' || source == 'accelerometer') {
        if (_storedSource != source || previousRaw < 0 || event < previousRaw) {
          delta = event;
        } else {
          delta = event - previousRaw;
        }
        _todaySteps = (_todaySteps + delta).clamp(0, 999999999);
        _baseline = 0;
      } else if (previousRaw < 0 ||
          (_storedSource.isNotEmpty && _storedSource != source)) {
        _baseline = event - _todaySteps;
        _todaySteps = (event - _baseline).clamp(0, 999999999);
        delta = nativeToday != null ? 0 : _todaySteps;
      } else if (event < previousRaw) {
        // TYPE_STEP_COUNTER resets after a device reboot. Preserve the
        // persisted daily total and continue from the new hardware baseline.
        _baseline = event - _todaySteps;
      } else {
        delta = event - previousRaw;
        _todaySteps = (event - _baseline).clamp(0, 999999999);
      }

      _storedRaw = event;
      _storedSource = source;
      if (delta > 0) {
        _hourlySteps[now.hour] = (_hourlySteps[now.hour] ?? 0) + delta;
      }
      if (nativeToday != null && nativeToday > _todaySteps) {
        _todaySteps = nativeToday.clamp(0, 999999999);
        final nativeHourly = _decodeHourlyJson(hourlyJson);
        if (nativeHourly != null && nativeHourly.isNotEmpty) {
          _hourlySteps
            ..clear()
            ..addAll(nativeHourly);
        }
      }

      final isFirstEvent = !_hasReceivedSensorEvent;
      _hasReceivedSensorEvent = true;
      // Repeated cumulative readings are not steps. Still emit the first
      // reading after each subscription so the UI can leave initializing.
      if (delta == 0 && !isFirstEvent) return;

      _schedulePersistence();
      _emit(
        StepTrackingState(
          steps: _todaySteps,
          status: StepTrackingStatus.connected,
          hourlySteps: Map.unmodifiable(_hourlySteps),
        ),
      );
    } on Object catch (error) {
      _emitTrackingError('Step data could not be saved: $error');
    }
  }

  void _emitTrackingError(String message) {
    _sensorTimeout?.cancel();
    _emit(
      StepTrackingState(
        steps: _todaySteps,
        status: StepTrackingStatus.error,
        message: message,
        hourlySteps: Map.unmodifiable(_hourlySteps),
      ),
    );
    _scheduleRetry();
  }

  void _scheduleRetry() {
    if (_disposed || _retryTimer?.isActive == true) return;
    _retryTimer = Timer(const Duration(seconds: 3), () {
      if (!_disposed) unawaited(start());
    });
  }

  Future<void> _saveActivityRecord() async {
    final goal = _prefs!.getInt('daily_step_goal') ?? 8000;
    await _activityRepository.saveRecord(
      ActivityRecord(
        date: DateTime.now(),
        steps: _todaySteps,
        goal: goal,
        activeMinutes: (_todaySteps / 100).round(),
        hourlySteps: Map.of(_hourlySteps),
      ),
    );
  }

  void _schedulePersistence() {
    _persistenceTimer?.cancel();
    _persistenceTimer = Timer(const Duration(milliseconds: 250), () {
      unawaited(_saveStoredData());
      unawaited(_saveActivityRecord());
    });
  }

  void _onError(Object error) {
    unawaited(_subscription?.cancel());
    _subscription = null;
    _emitTrackingError('Android step sensor stream failed: $error');
  }

  void _onDone() {
    unawaited(_subscription?.cancel());
    _subscription = null;
    _emitTrackingError('The Android step sensor stream ended unexpectedly.');
  }

  Future<void> _saveStoredData() async {
    await _prefs!.setString('step_tracking_date', _storedDate);
    await _prefs!.setInt('step_tracking_raw', _storedRaw);
    await _prefs!.setInt('step_tracking_baseline', _baseline);
    await _prefs!.setInt('step_tracking_today', _todaySteps);
    await _prefs!.setString('step_tracking_source', _storedSource);
    await _prefs!.setString(
      'step_tracking_hourly',
      jsonEncode(
        _hourlySteps.map((key, value) => MapEntry(key.toString(), value)),
      ),
    );
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _sensorTimeout?.cancel();
    _retryTimer?.cancel();
    _persistenceTimer?.cancel();
    await _subscription?.cancel();
    await _controller.close();
  }

  static Future<bool> hasStepCounter() async {
    const channel = MethodChannel('step_counting/sensors');
    final available = await channel.invokeMethod<bool>('hasStepCounter');
    return available ?? false;
  }

  static Future<bool> hasStepSensor() async {
    const channel = MethodChannel('step_counting/sensors');
    final available = await channel.invokeMethod<bool>('hasStepSensor');
    return available ?? false;
  }

  static Future<bool> hasAccelerometer() async {
    const channel = MethodChannel('step_counting/sensors');
    final available = await channel.invokeMethod<bool>('hasAccelerometer');
    return available ?? false;
  }

  static Future<bool> isIgnoringBatteryOptimizations() async {
    try {
      const channel = MethodChannel('step_counting/sensors');
      final ignoring =
          await channel.invokeMethod<bool>('isIgnoringBatteryOptimizations');
      return ignoring ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<void> openBatteryOptimizationSettings() async {
    try {
      const channel = MethodChannel('step_counting/sensors');
      await channel.invokeMethod<bool>('openBatteryOptimizationSettings');
    } on PlatformException {
      await openAppSettings();
    } on MissingPluginException {
      await openAppSettings();
    }
  }

  static Stream<dynamic> _androidStepCountStream() {
    const channel = EventChannel('step_counting/sensor_events');
    return channel.receiveBroadcastStream().map((event) {
      if (event is Map) {
        return event;
      }
      if (event is num) return event;
      return event;
    });
  }
}
