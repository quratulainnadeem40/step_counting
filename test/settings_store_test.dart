import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:step_counting/navigation/tutorial_overlay.dart';
import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/services/activity_repository.dart';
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
      birthday: DateTime(1995, 4, 12),
      weightKg: 62,
    );

    expect(SettingsStore.instance.value.firstName, 'Qurat ul Ain');
    expect(SettingsStore.instance.value.gender, 'Female');
    expect(SettingsStore.instance.value.heightCm, 168);
    expect(SettingsStore.instance.value.birthday, DateTime(1995, 4, 12));
    expect(SettingsStore.instance.value.weightKg, 62);
  });

  test('daily goal change updates only today activity goal', () async {
    SharedPreferences.setMockInitialValues({});
    await SettingsStore.instance.reload();
    final repository = ActivityRepository();
    final today = DateTime.now();
    await repository.saveRecord(
      ActivityRecord(date: today, steps: 5000, goal: 8000, activeMinutes: 50),
    );
    await repository.saveRecord(
      ActivityRecord(
        date: today.subtract(const Duration(days: 1)),
        steps: 7000,
        goal: 8000,
        activeMinutes: 70,
      ),
    );

    await SettingsStore.instance.update(
      SettingsStore.instance.value.copyWith(dailyGoal: 10000),
    );

    final records = await repository.getRecords();
    final todayRecord = records.firstWhere(
      (record) =>
          ActivityRecord.dateKey(record.date) == ActivityRecord.dateKey(today),
    );
    final yesterdayRecord = records.firstWhere(
      (record) =>
          ActivityRecord.dateKey(record.date) ==
          ActivityRecord.dateKey(today.subtract(const Duration(days: 1))),
    );
    expect(todayRecord.goal, 10000);
    expect(yesterdayRecord.goal, 8000);
  });

  test('invalid enum settings fall back safely', () async {
    SharedPreferences.setMockInitialValues({
      'distance_unit': 'unknown',
      'weight_unit': 'unknown',
      'height_unit': 'unknown',
      'water_unit': 'unknown',
      'theme_mode': 'unknown',
    });
    await SettingsStore.instance.reload();

    expect(SettingsStore.instance.value.distanceUnit, DistanceUnit.kilometers);
    expect(SettingsStore.instance.value.weightUnit, WeightUnit.kilograms);
    expect(SettingsStore.instance.value.heightUnit, HeightUnit.centimeters);
    expect(SettingsStore.instance.value.waterUnit, WaterUnit.milliliters);
    expect(SettingsStore.instance.value.themeMode, ThemeMode.system);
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
    await tester.tap(find.text('Finish'));
    await tester.pump();
    expect(getStarted, 1);
  });
}
