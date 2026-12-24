import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pedometer/pedometer.dart';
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
  });

  final int steps;
  final StepTrackingStatus status;
  final String? message;
}

class StepTrackingService {
  StepTrackingService({
    Future<PermissionStatus> Function()? permissionStatus,
    Future<PermissionStatus> Function()? requestPermission,
    Future<bool> Function()? hasStepCounter,
    Stream<int> Function()? stepCountStream,
    Duration sensorTimeout = const Duration(seconds: 8),
    this.isWeb = kIsWeb,
  }) : _permissionStatus =
           permissionStatus ?? (() => Permission.activityRecognition.status),
       _requestPermission =
           requestPermission ??
           (() => Permission.activityRecognition.request()),
       _hasStepCounter = hasStepCounter ?? StepTrackingService.hasStepCounter,
       _stepCountStream =
           stepCountStream ??
           (() => Pedometer.stepCountStream.map((event) => event.steps)),
       _sensorTimeoutDuration = sensorTimeout;

  final _controller = StreamController<StepTrackingState>.broadcast();
  final Future<PermissionStatus> Function() _permissionStatus;
  final Future<PermissionStatus> Function() _requestPermission;
  final Future<bool> Function() _hasStepCounter;
  final Stream<int> Function() _stepCountStream;
  final Duration _sensorTimeoutDuration;
  final bool isWeb;
  StreamSubscription<int>? _subscription;
  Timer? _sensorTimeout;
  SharedPreferences? _prefs;
  final _activityRepository = ActivityRepository();
  int _storedRaw = -1;
  int _baseline = -1;
  int _todaySteps = 0;
  final Map<int, int> _hourlySteps = {};
  String _storedDate = '';
  bool _startInProgress = false;
  bool _disposed = false;
  Future<void> _pendingPersistence = Future<void>.value();

  Stream<StepTrackingState> get stream => _controller.stream;

  Future<void> start() async {
    if (_disposed || _startInProgress) return;
    _startInProgress = true;
    _sensorTimeout?.cancel();
    _controller.add(
      const StepTrackingState(
        steps: 0,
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
        _controller.add(
          const StepTrackingState(
            steps: 0,
            status: StepTrackingStatus.permissionDenied,
            message: 'Physical activity permission is required to read your Android step sensor.',
          ),
        );
        return;
      }

      if (!permission.isGranted) {
        _controller.add(
          const StepTrackingState(
            steps: 0,
            status: StepTrackingStatus.permissionRequired,
            message: 'Allow physical activity access to read your Android step sensor.',
          ),
        );
        final requested = await _requestPermission();
        if (!requested.isGranted) {
          _controller.add(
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
          'This device does not provide a compatible Android step counter.',
        );
        return;
      }
      _controller.add(
        StepTrackingState(
          steps: _todaySteps,
          status: StepTrackingStatus.initializing,
        ),
      );

      await _subscription?.cancel();
      _sensorTimeout = Timer(_sensorTimeoutDuration, () {
        _emitSensorUnavailable(
          'No step sensor event was received. Check sensor access and retry.',
        );
      });
      _subscription = _stepCountStream().listen(
        _onStepCount,
        onError: _onError,
        onDone: _onDone,
      );
    } on Exception catch (error) {
      _sensorTimeout?.cancel();
      _controller.add(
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
    _controller.add(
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
    _hourlySteps.clear();
    final rawHourly = _prefs!.getString('step_tracking_hourly');
    if (rawHourly != null) {
      final decoded = jsonDecode(rawHourly) as Map<String, Object?>;
      for (final entry in decoded.entries) {
        _hourlySteps[int.parse(entry.key)] = entry.value as int;
      }
    }

    if (_storedDate != today) {
      _storedDate = today;
      _storedRaw = -1;
      _baseline = -1;
      _todaySteps = 0;
      _hourlySteps.clear();
      await _saveStoredData();
    }
  }

  Future<void> _onStepCount(int event) async {
    try {
      _sensorTimeout?.cancel();
      final today = _dateKey(DateTime.now());
      final previousRaw = _storedRaw;
      if (_storedDate != today) {
        _storedDate = today;
        _baseline = event;
        _todaySteps = 0;
      } else if (_baseline < 0 && _storedRaw < 0) {
        _baseline = _todaySteps > 0 ? event - _todaySteps : event;
        _todaySteps = (event - _baseline).clamp(0, 999999999);
      } else if (event < _storedRaw) {
        // Android resets TYPE_STEP_COUNTER after a reboot. Preserve today's
        // stored steps and make the post-reboot counter continue from them.
        _baseline = event - _todaySteps;
        _todaySteps = (event - _baseline).clamp(0, 999999999);
      } else {
        _todaySteps = event - _baseline;
      }
      _storedRaw = event;
      final currentHour = DateTime.now().hour;
      if (previousRaw >= 0 && event >= previousRaw) {
        final delta = event - previousRaw;
        _hourlySteps[currentHour] = (_hourlySteps[currentHour] ?? 0) + delta;
      }
      _controller.add(
        StepTrackingState(
          steps: _todaySteps,
          status: StepTrackingStatus.connected,
        ),
      );

      Future<void> persist() async {
        await _saveStoredData();
        await _saveActivityRecord();
      }

      _pendingPersistence = _pendingPersistence.then(
        (_) => persist(),
        onError: (Object _) => persist(),
      );
      await _pendingPersistence;
    } on Exception catch (error) {
      _sensorTimeout?.cancel();
      _controller.add(
        StepTrackingState(
          steps: _todaySteps,
          status: StepTrackingStatus.error,
          message: 'Step data could not be saved: ${error.toString()}',
        ),
      );
    }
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

  void _onError(Object error) {
    _sensorTimeout?.cancel();
    _controller.add(
      StepTrackingState(
        steps: _todaySteps,
        status: StepTrackingStatus.error,
        message: error.toString(),
      ),
    );
  }

  void _onDone() {
    _sensorTimeout?.cancel();
    _controller.add(
      StepTrackingState(
        steps: _todaySteps,
        status: StepTrackingStatus.error,
        message: 'The Android step sensor stream ended unexpectedly.',
      ),
    );
  }

  Future<void> _saveStoredData() async {
    await _prefs!.setString('step_tracking_date', _storedDate);
    await _prefs!.setInt('step_tracking_raw', _storedRaw);
    await _prefs!.setInt('step_tracking_baseline', _baseline);
    await _prefs!.setInt('step_tracking_today', _todaySteps);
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
    await _subscription?.cancel();
    await _controller.close();
  }

  static Future<bool> hasStepCounter() async {
    const channel = MethodChannel('step_counting/sensors');
    final available = await channel.invokeMethod<bool>('hasStepCounter');
    return available ?? false;
  }
}
