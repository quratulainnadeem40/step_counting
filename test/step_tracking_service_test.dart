import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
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

      expect(states.last.status, StepTrackingStatus.unavailable);
      expect(states.last.message, contains('Step tracking could not start'));

      await subscription.cancel();
      await service.dispose();
    },
  );
}
