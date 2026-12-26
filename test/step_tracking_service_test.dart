import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:step_counting/services/step_tracking_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'permission API failure emits unavailable instead of staying loading',
    () async {
      const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async {
            throw MissingPluginException();
          });

      final service = StepTrackingService();
      final states = <StepTrackingState>[];
      final subscription = service.stream.listen(states.add);

      await service.start();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(states.last.status, StepTrackingStatus.error);
      expect(states.last.message, contains('Step tracking could not start'));

      await subscription.cancel();
      await service.dispose();
    },
  );

  test('web emits sensor unavailable without querying permissions', () async {
    var permissionChecked = false;
    final service = StepTrackingService(
      isWeb: true,
      permissionStatus: () async {
        permissionChecked = true;
        return PermissionStatus.granted;
      },
    );
    final states = <StepTrackingState>[];
    final subscription = service.stream.listen(states.add);

    await service.start();
    await Future<void>.delayed(Duration.zero);

    expect(permissionChecked, isFalse);
    expect(states.last.status, StepTrackingStatus.sensorUnavailable);
    expect(states.last.message, contains('not supported in this browser'));

    await subscription.cancel();
    await service.dispose();
  });

  test('permission denial emits permission denied', () async {
    SharedPreferences.setMockInitialValues({});
    final service = StepTrackingService(
      permissionStatus: () async => PermissionStatus.denied,
      requestPermission: () async => PermissionStatus.denied,
      hasStepCounter: () async => true,
      hasAccelerometer: () async => false,
      stepCountStream: () => const Stream<int>.empty(),
    );
    final states = <StepTrackingState>[];
    final subscription = service.stream.listen(states.add);

    await service.start();
    await Future<void>.delayed(Duration.zero);

    expect(states.last.status, StepTrackingStatus.permissionDenied);
    expect(
      states.any(
        (state) => state.status == StepTrackingStatus.permissionRequired,
      ),
      isTrue,
    );

    await subscription.cancel();
    await service.dispose();
  });

  test('unsupported device emits sensor unavailable', () async {
    SharedPreferences.setMockInitialValues({});
    final service = StepTrackingService(
      permissionStatus: () async => PermissionStatus.granted,
      hasStepCounter: () async => false,
      stepCountStream: () => const Stream<int>.empty(),
    );
    final states = <StepTrackingState>[];
    final subscription = service.stream.listen(states.add);

    await service.start();
    await Future<void>.delayed(Duration.zero);

    expect(states.last.status, StepTrackingStatus.sensorUnavailable);
    expect(states.last.message, contains('does not provide'));

    await subscription.cancel();
    await service.dispose();
  });

  test('sensor timeout exposes connected once the stream is registered', () async {
    SharedPreferences.setMockInitialValues({});
    final sensorController = StreamController<int>();
    final service = StepTrackingService(
      permissionStatus: () async => PermissionStatus.granted,
      hasStepCounter: () async => true,
      stepCountStream: () => sensorController.stream,
      sensorTimeout: const Duration(milliseconds: 10),
    );
    final states = <StepTrackingState>[];
    final subscription = service.stream.listen(states.add);

    await service.start();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(states.last.status, StepTrackingStatus.connected);
    expect(states.last.message, contains('Waiting for the first hardware event'));

    await subscription.cancel();
    await service.dispose();
    await sensorController.close();
  });

  test('sensor stream error emits error', () async {
    SharedPreferences.setMockInitialValues({});
    final service = StepTrackingService(
      permissionStatus: () async => PermissionStatus.granted,
      hasStepCounter: () async => true,
      stepCountStream: () => Stream.error(Exception('sensor failed')),
    );
    final states = <StepTrackingState>[];
    final subscription = service.stream.listen(states.add);

    await service.start();
    await Future<void>.delayed(Duration.zero);

    expect(states.last.status, StepTrackingStatus.error);

    await subscription.cancel();
    await service.dispose();
  });

  test('live sensor events update step totals and hourly deltas', () async {
    final today = DateTime.now();
    final dateKey =
        '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';
    SharedPreferences.setMockInitialValues({
      'step_tracking_date': dateKey,
      'step_tracking_raw': 99,
      'step_tracking_baseline': 80,
      'step_tracking_today': 19,
    });
    final sensorController = StreamController<int>();
    final service = StepTrackingService(
      permissionStatus: () async => PermissionStatus.granted,
      hasStepCounter: () async => true,
      stepCountStream: () => sensorController.stream,
    );
    final states = <StepTrackingState>[];
    final subscription = service.stream.listen(states.add);

    await service.start();
    sensorController.add(100);
    sensorController.add(101);
    sensorController.add(104);
    await Future<void>.delayed(const Duration(milliseconds: 400));

    expect(
      states
          .where(
            (state) =>
                state.status == StepTrackingStatus.connected &&
                state.message == null,
          )
          .map((state) => state.steps),
      [20, 21, 24],
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('step_tracking_today'), 24);
    expect(prefs.getInt('step_tracking_raw'), 104);
    final hourlySteps = jsonDecode(
      prefs.getString('step_tracking_hourly')!,
    ) as Map<String, dynamic>;
    expect(hourlySteps['${DateTime.now().hour}'], 5);

    await subscription.cancel();
    await service.dispose();
    await sensorController.close();
  });

  test(
    'counter reset preserves today steps and continues live updates',
    () async {
      final today = DateTime.now();
      final dateKey =
          '${today.year.toString().padLeft(4, '0')}-'
          '${today.month.toString().padLeft(2, '0')}-'
          '${today.day.toString().padLeft(2, '0')}';
      SharedPreferences.setMockInitialValues({
        'step_tracking_date': dateKey,
        'step_tracking_raw': 500,
        'step_tracking_baseline': 480,
        'step_tracking_today': 20,
      });
      final sensorController = StreamController<int>();
      final service = StepTrackingService(
        permissionStatus: () async => PermissionStatus.granted,
        hasStepCounter: () async => true,
        stepCountStream: () => sensorController.stream,
      );
      final states = <StepTrackingState>[];
      final subscription = service.stream.listen(states.add);

      await service.start();
      sensorController.add(5); // Counter restarted after a reboot.
      await Future<void>.delayed(const Duration(milliseconds: 5));
      sensorController.add(8);
      await Future<void>.delayed(const Duration(milliseconds: 400));

      expect(
        states
            .where(
              (state) =>
                  state.status == StepTrackingStatus.connected &&
                  state.message == null,
            )
            .map((state) => state.steps),
        [20, 23],
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('step_tracking_today'), 23);
      expect(prefs.getInt('step_tracking_raw'), 8);

      await subscription.cancel();
      await service.dispose();
      await sensorController.close();
    },
  );
  test('duplicate cumulative sensor readings never add duplicate steps', () async {
    final today = DateTime.now();
    final dateKey =
        '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';
    SharedPreferences.setMockInitialValues({
      'step_tracking_date': dateKey,
      'step_tracking_raw': 250,
      'step_tracking_baseline': 200,
      'step_tracking_today': 50,
    });
    final sensorController = StreamController<int>();
    final service = StepTrackingService(
      permissionStatus: () async => PermissionStatus.granted,
      hasStepCounter: () async => true,
      stepCountStream: () => sensorController.stream,
    );
    final states = <StepTrackingState>[];
    final subscription = service.stream.listen(states.add);

    await service.start();
    sensorController.add(251);
    sensorController.add(251); // Same cumulative value is not a new step.
    sensorController.add(252);
    await Future<void>.delayed(const Duration(milliseconds: 400));

    final connected = states
        .where(
          (state) =>
              state.status == StepTrackingStatus.connected &&
              state.message == null,
        )
        .toList();
    expect(connected.map((state) => state.steps), [51, 52]);
    expect(connected.last.hourlySteps.values.fold(0, (a, b) => a + b), 2);

    await subscription.cancel();
    await service.dispose();
    await sensorController.close();
  });

  test('first sensor event after a date change counts its real delta', () async {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final yesterdayKey =
        '${yesterday.year.toString().padLeft(4, '0')}-'
        '${yesterday.month.toString().padLeft(2, '0')}-'
        '${yesterday.day.toString().padLeft(2, '0')}';
    SharedPreferences.setMockInitialValues({
      'step_tracking_date': yesterdayKey,
      'step_tracking_raw': 900,
      'step_tracking_baseline': 850,
      'step_tracking_today': 50,
    });
    final sensorController = StreamController<int>();
    final service = StepTrackingService(
      permissionStatus: () async => PermissionStatus.granted,
      hasStepCounter: () async => true,
      stepCountStream: () => sensorController.stream,
    );
    final states = <StepTrackingState>[];
    final subscription = service.stream.listen(states.add);

    await service.start();
    sensorController.add(901);
    await Future<void>.delayed(const Duration(milliseconds: 400));

    final connected = states
        .where((state) => state.status == StepTrackingStatus.connected)
        .toList();
    expect(connected.last.steps, 1);
    expect(connected.last.hourlySteps.values.fold(0, (a, b) => a + b), 1);

    await subscription.cancel();
    await service.dispose();
    await sensorController.close();
  });

  test('permission denial stops even if accelerometer exists', () async {
    SharedPreferences.setMockInitialValues({});
    final service = StepTrackingService(
      permissionStatus: () async => PermissionStatus.permanentlyDenied,
      hasStepCounter: () async => true,
      hasAccelerometer: () async => true,
      stepCountStream: () => const Stream<int>.empty(),
    );
    final states = <StepTrackingState>[];
    final subscription = service.stream.listen(states.add);

    await service.start();
    await Future<void>.delayed(Duration.zero);

    expect(states.last.status, StepTrackingStatus.permissionDenied);

    await subscription.cancel();
    await service.dispose();
  });

  test('native snapshot and delta events sync background steps accurately', () async {
    final today = DateTime.now();
    final dateKey =
        '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';
    SharedPreferences.setMockInitialValues({
      'step_tracking_date': dateKey,
      'step_tracking_today': 10,
    });
    final sensorController = StreamController<Map<String, Object?>>();
    final service = StepTrackingService(
      permissionStatus: () async => PermissionStatus.granted,
      hasStepCounter: () async => true,
      stepCountStream: () => sensorController.stream,
    );
    final states = <StepTrackingState>[];
    final subscription = service.stream.listen(states.add);

    await service.start();
    sensorController.add({
      'isSnapshot': true,
      'date': dateKey,
      'todaySteps': 35,
      'hourlyJson': jsonEncode({'${today.hour}': 35}),
    });
    sensorController.add({
      'value': 1,
      'delta': 1,
      'source': 'detector',
      'todaySteps': 36,
      'hourlyJson': jsonEncode({'${today.hour}': 36}),
    });
    await Future<void>.delayed(const Duration(milliseconds: 400));

    final connected = states
        .where(
          (state) =>
              state.status == StepTrackingStatus.connected &&
              state.message == null,
        )
        .toList();
    expect(connected.map((s) => s.steps), [35, 36]);

    await subscription.cancel();
    await service.dispose();
    await sensorController.close();
  });

}
