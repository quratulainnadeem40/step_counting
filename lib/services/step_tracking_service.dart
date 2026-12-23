import 'dart:async';
import 'dart:convert';

import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/services/activity_repository.dart';

enum StepTrackingStatus { loading, tracking, permissionDenied, unavailable }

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
  StepTrackingService();

  final _controller = StreamController<StepTrackingState>.broadcast();
  StreamSubscription<StepCount>? _subscription;
  Timer? _sensorTimeout;
  SharedPreferences? _prefs;
  final _activityRepository = ActivityRepository();
  int _storedRaw = -1;
  int _baseline = -1;
  int _todaySteps = 0;
  final Map<int, int> _hourlySteps = {};
  String _storedDate = '';

  Stream<StepTrackingState> get stream => _controller.stream;

  Future<void> start() async {
    _sensorTimeout?.cancel();
    _controller.add(
      const StepTrackingState(steps: 0, status: StepTrackingStatus.loading),
    );

    try {
      final permission = await Permission.activityRecognition.request();
      if (!permission.isGranted) {
        _controller.add(
          const StepTrackingState(
            steps: 0,
            status: StepTrackingStatus.permissionDenied,
            message: 'Physical activity permission is required to read your Android step sensor.',
          ),
        );
        return;
      }

      _prefs ??= await SharedPreferences.getInstance();
      await _loadStoredData();
      _controller.add(
        StepTrackingState(
          steps: _todaySteps,
          status: StepTrackingStatus.loading,
        ),
      );

      await _subscription?.cancel();
      _sensorTimeout = Timer(const Duration(seconds: 8), () {
        _controller.add(
          StepTrackingState(
            steps: _todaySteps,
            status: StepTrackingStatus.unavailable,
            message: 'No step sensor event was received. Check sensor access and retry.',
          ),
        );
      });
      _subscription = Pedometer.stepCountStream.listen(
        _onStepCount,
        onError: _onError,
      );
    } on Exception catch (error) {
      _sensorTimeout?.cancel();
      _controller.add(
        StepTrackingState(
          steps: _todaySteps,
          status: StepTrackingStatus.unavailable,
          message: 'Step tracking could not start: ${error.toString()}',
        ),
      );
    }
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

  Future<void> _onStepCount(StepCount event) async {
    try {
      _sensorTimeout?.cancel();
      final today = _dateKey(DateTime.now());
      if (_storedDate != today) {
        _storedDate = today;
        _baseline = event.steps;
        _todaySteps = 0;
      } else if (_baseline < 0 || event.steps < _storedRaw) {
        _baseline = event.steps;
        _todaySteps = 0;
      } else {
        _todaySteps = event.steps - _baseline;
      }

      _storedRaw = event.steps;
      final currentHour = DateTime.now().hour;
      final previousRaw = _prefs!.getInt('step_tracking_raw') ?? -1;
      if (previousRaw >= 0 && event.steps >= previousRaw) {
        final delta = event.steps - previousRaw;
        _hourlySteps[currentHour] = (_hourlySteps[currentHour] ?? 0) + delta;
      }
      await _saveStoredData();
      await _saveActivityRecord();
      _controller.add(
        StepTrackingState(
          steps: _todaySteps,
          status: StepTrackingStatus.tracking,
        ),
      );
    } on Exception catch (error) {
      _sensorTimeout?.cancel();
      _controller.add(
        StepTrackingState(
          steps: _todaySteps,
          status: StepTrackingStatus.unavailable,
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
        status: StepTrackingStatus.unavailable,
        message: error.toString(),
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
    _sensorTimeout?.cancel();
    await _subscription?.cancel();
    await _controller.close();
  }
}
