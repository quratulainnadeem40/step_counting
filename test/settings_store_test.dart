import 'package:flutter/material.dart';

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:step_counting/navigation/tutorial_overlay.dart';
import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/services/activity_repository.dart';
import 'package:step_counting/services/settings_store.dart';

void main() {
  test('completed onboarding persists a complete profile', () async {
    SharedPreferences.setMockInitialValues({});
    await SettingsStore.instance.reload();

    await SettingsStore.instance.completeOnboarding(
      firstName: 'Alex',
      lastName: 'Marie Smith',
      gender: 'Male',
      heightCm: 178,
      weightKg: 74,
      birthday: DateTime(1992, 8, 20),
      fitnessGoal: 'Improve fitness',
      goal: 10000,
      heightUnit: HeightUnit.centimeters,
      weightUnit: WeightUnit.kilograms,
      activityPermissionGranted: false,
      notificationPermissionGranted: true,
    );

    expect(SettingsStore.instance.onboardingCompleted, isTrue);
    expect(SettingsStore.instance.hasCompleteProfile, isTrue);
    expect(SettingsStore.instance.value.fitnessGoal, 'Improve fitness');
    expect(SettingsStore.instance.value.fullName, 'Alex Marie Smith');

    await SettingsStore.instance.reload();
    expect(SettingsStore.instance.onboardingCompleted, isTrue);
    expect(SettingsStore.instance.value.dailyGoal, 10000);
    expect(SettingsStore.instance.value.fullName, 'Alex Marie Smith');
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('profile_first_name'), 'Alex');
    expect(preferences.getString('profile_last_name'), 'Marie Smith');
  });

  test('corrupted completed profile does not bypass onboarding', () async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'profile_schema_version': 1,
      'profile_initialized': true,
      'profile_first_name': 'Alex',
      'profile_gender': '',
      'profile_birthday': '1992-08-20T00:00:00.000',
      'profile_height_cm': 178.0,
      'profile_weight_kg': 74.0,
      'daily_step_goal': 10000,
    });
    await SettingsStore.instance.reload();

    expect(SettingsStore.instance.onboardingCompleted, isFalse);
  });

  test('legacy initialized profile remains eligible for direct home', () async {
    SharedPreferences.setMockInitialValues({
      'profile_initialized': true,
      'profile_first_name': 'Alex',
      'profile_gender': 'Male',
      'profile_birthday': '1992-08-20T00:00:00.000',
      'profile_height_cm': 178.0,
      'profile_weight_kg': 74.0,
      'daily_step_goal': 10000,
    });
    await SettingsStore.instance.reload();

    expect(SettingsStore.instance.onboardingCompleted, isTrue);
  });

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

  test('backup and restore preserve local app data', () async {
    SharedPreferences.setMockInitialValues({
      'profile_first_name': 'Alex',
      'daily_step_goal': 9000,
      'water_2026-12-23': ['250', '300'],
      'activity_records_v1': [
        jsonEncode({
          'date': '2026-12-23',
          'steps': 5000,
          'goal': 9000,
          'activeMinutes': 50,
          'hourlySteps': {},
        }),
      ],
    });
    await SettingsStore.instance.reload();

    final backup = await SettingsStore.instance.backupJson();
    final decoded = jsonDecode(backup) as Map<String, Object?>;
    expect(decoded['version'], 1);
    final data = decoded['data'] as Map<String, Object?>;
    expect(data['profile_first_name'], 'Alex');
    expect(data['daily_step_goal'], 9000);
    expect(data['water_2026-12-23'], ['250', '300']);
    expect(data['activity_records_v1'], isA<List<Object?>>());

    SharedPreferences.setMockInitialValues({'daily_step_goal': 3000});
    await SettingsStore.instance.reload();
    await SettingsStore.instance.restoreJson(backup);

    expect(SettingsStore.instance.value.firstName, 'Alex');
    expect(SettingsStore.instance.value.dailyGoal, 9000);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('water_2026-12-23'), ['250', '300']);
    expect(prefs.getStringList('activity_records_v1'), isNotEmpty);
  });

  test('invalid restore leaves existing preferences unchanged', () async {
    SharedPreferences.setMockInitialValues({
      'profile_first_name': 'Original',
      'daily_step_goal': 9000,
    });
    await SettingsStore.instance.reload();

    await expectLater(
      SettingsStore.instance.restoreJson(
        jsonEncode({
          'version': 1,
          'data': {
            'profile_first_name': {'invalid': true},
          },
        }),
      ),
      throwsFormatException,
    );

    expect(SettingsStore.instance.value.firstName, 'Original');
    expect(SettingsStore.instance.value.dailyGoal, 9000);
  });

  testWidgets('tutorial card remains visible and closable', (
    WidgetTester tester,
  ) async {
    final stepCounter = GlobalKey();
    var next = 0;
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

    expect(find.text('Back'), findsNothing);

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
