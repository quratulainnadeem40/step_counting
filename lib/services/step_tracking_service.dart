import 'dart:async';

import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  SharedPreferences? _prefs;
  int _storedRaw = -1;
  int _baseline = -1;
  int _todaySteps = 0;
  String _storedDate = '';

  Stream<StepTrackingState> get stream => _controller.stream;

  Future<void> start() async {
    _controller.add(
      const StepTrackingState(steps: 0, status: StepTrackingStatus.loading),
    );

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
      StepTrackingState(steps: _todaySteps, status: StepTrackingStatus.loading),
    );

    await _subscription?.cancel();
    try {
      _subscription = Pedometer.stepCountStream.listen(
        _onStepCount,
        onError: _onError,
      );
    } on Exception catch (_) {
      _controller.add(
        const StepTrackingState(
          steps: 0,
          status: StepTrackingStatus.unavailable,
          message: 'The Android step sensor is unavailable on this device.',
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

    if (_storedDate != today) {
      _storedDate = today;
      _storedRaw = -1;
      _baseline = -1;
      _todaySteps = 0;
      await _saveStoredData();
    }
  }

  Future<void> _onStepCount(StepCount event) async {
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
    await _saveStoredData();
    _controller.add(
      StepTrackingState(
        steps: _todaySteps,
        status: StepTrackingStatus.tracking,
      ),
    );
  }

  void _onError(Object error) {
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
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Future<void> dispose() async {
    await _subscription?.cancel();
    await _controller.close();
  }
}
