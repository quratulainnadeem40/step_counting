import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pedometer/pedometer.dart';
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
      stepCountStream: () => const Stream.empty(),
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
      stepCountStream: () => const Stream.empty(),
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

  test('sensor timeout emits sensor unavailable', () async {
    SharedPreferences.setMockInitialValues({});
    final sensorController = StreamController<StepCount>();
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

    expect(states.last.status, StepTrackingStatus.sensorUnavailable);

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
}
