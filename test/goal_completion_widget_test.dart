import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/models/achievement_model.dart';
import 'package:step_counting/navigation/main_navigation.dart';
import 'package:step_counting/screens/home/home_screen.dart';
import 'package:step_counting/screens/reports/achievements_screen.dart';
import 'package:step_counting/services/achievement_repository.dart';
import 'package:step_counting/services/settings_store.dart';
import 'package:step_counting/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('water goal completion is saved and can be reviewed', (
    WidgetTester tester,
  ) async {
    final todayKey = ActivityRecord.dateKey(DateTime.now());
    SharedPreferences.setMockInitialValues({
      'tutorial_completed': true,
      'daily_water_goal': 2000,
      'water_$todayKey': ['1500', '500'],
    });
    await SettingsStore.instance.reload();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: const MainNavigation(
          firstName: 'Alex',
          gender: 'Prefer Not to Say',
          heightCm: 170,
          initialGoal: 8000,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Water Goal Completed!'), findsOneWidget);
    final completions = await AchievementRepository().getGoalCompletions();
    expect(completions, hasLength(1));
    expect(completions.single.kind, GoalCompletionKind.water);
    expect(completions.single.progress, 2000);

    await tester.tap(find.text('Review Water Goal'));
    await tester.pumpAndSettle();
    expect(find.text('Water Preferences'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: const MainNavigation(
          firstName: 'Alex',
          gender: 'Prefer Not to Say',
          heightCm: 170,
          initialGoal: 8000,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Water Goal Completed!'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('completion dialog distinguishes step and water goals', (
    WidgetTester tester,
  ) async {
    var reviewed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: Scaffold(
          body: GoalCompletionDialog(
            kind: GoalCompletionKind.steps,
            goal: 8000,
            progress: 8200,
            waterUnit: WaterUnit.milliliters,
            onReview: () => reviewed = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Step Goal Completed!'), findsOneWidget);
    expect(find.text('8,000 steps'), findsOneWidget);
    expect(find.text('8,200 steps'), findsOneWidget);
    await tester.tap(find.text('Review Next Goal'));
    await tester.pumpAndSettle();
    expect(reviewed, isTrue);
  });

  testWidgets('Achievements displays persisted completion records', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await SettingsStore.instance.reload();
    final now = DateTime.now();
    await AchievementRepository().saveGoalCompletion(
      GoalCompletionModel(
        kind: GoalCompletionKind.steps,
        date: now,
        goal: 8000,
        progress: 8500,
        completedAt: now,
      ),
    );
    await AchievementRepository().saveGoalCompletion(
      GoalCompletionModel(
        kind: GoalCompletionKind.water,
        date: now,
        goal: 2000,
        progress: 2200,
        completedAt: now,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(
          highContrast: false,
          reduceMotion: false,
        ).copyWith(splashFactory: NoSplash.splashFactory),
        home: const AchievementsScreen(heightCm: 170),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Goal Completions'), findsOneWidget);
    expect(find.text('Step Goal Completed'), findsOneWidget);
    expect(find.text('Water Goal Completed'), findsOneWidget);
    expect(find.textContaining('8,500 / 8,000 steps'), findsOneWidget);
    expect(find.textContaining('2,200 / 2,000 ml'), findsOneWidget);
  });
}
