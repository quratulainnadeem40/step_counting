import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:step_counting/navigation/tutorial_overlay.dart';
import 'package:step_counting/services/settings_store.dart';

void main() {
  test('onboarding name replaces an existing default profile', () async {
    SharedPreferences.setMockInitialValues({
      'profile_initialized': true,
      'profile_first_name': 'Friend',
    });
    await SettingsStore.instance.reload();

    await SettingsStore.instance.initializeOnboarding(
      firstName: 'Qurat ul Ain',
      gender: 'Female',
      heightCm: 168,
      goal: 8000,
    );

    expect(SettingsStore.instance.value.firstName, 'Qurat ul Ain');
    expect(SettingsStore.instance.value.gender, 'Female');
    expect(SettingsStore.instance.value.heightCm, 168);
  });

  testWidgets('tutorial card remains visible and closable', (
    WidgetTester tester,
  ) async {
    final stepCounter = GlobalKey();
    var next = 0;
    var back = 0;
    var skip = 0;
    var close = 0;
    var getStarted = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                top: 40,
                left: 40,
                child: Container(
                  key: stepCounter,
                  width: 180,
                  height: 180,
                  color: Colors.teal,
                ),
              ),
              Positioned.fill(
                child: TutorialOverlay(
                  step: TutorialStep.stepCounter,
                  targetRect: Rect.fromLTWH(40, 40, 180, 180),
                  onNext: () => next++,
                  onBack: () => back++,
                  onSkip: () => skip++,
                  onClose: () => close++,
                  onGetStarted: () => getStarted++,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Home Step Counter'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.byTooltip('Close tutorial'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(next, 1);

    await tester.tap(find.text('Back'));
    await tester.pump();
    expect(back, 1);

    await tester.tap(find.text('Skip'));
    await tester.pump();
    expect(skip, 1);

    await tester.tap(find.byTooltip('Close tutorial'));
    await tester.pump();
    expect(close, 1);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TutorialOverlay(
            step: TutorialStep.settings,
            targetRect: Rect.fromLTWH(40, 40, 180, 180),
            onNext: () {},
            onBack: () {},
            onSkip: () {},
            onClose: () {},
            onGetStarted: () => getStarted++,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Get Started'));
    await tester.pump();
    expect(getStarted, 1);
  });
}
