import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:step_counting/main.dart';
import 'package:step_counting/navigation/main_navigation.dart';
import 'package:step_counting/services/settings_store.dart';

void main() {
  testWidgets('welcome starts onboarding', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const StepTrackApp());
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('StepTrack'), findsOneWidget);
    expect(find.text('Every Step Counts'), findsOneWidget);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.text('Tell Us About Yourself'), findsOneWidget);
  });

  testWidgets('main navigation has exactly three tabs', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({'tutorial_completed': true});
    await SettingsStore.instance.reload();
    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigation(
          firstName: 'Alex',
          gender: 'Prefer Not to Say',
          heightCm: 170,
          initialGoal: 8000,
        ),
      ),
    );

    expect(find.byType(NavigationDestination), findsNWidgets(3));
    expect(find.text('Home'), findsOneWidget);

    await tester.tap(find.text('Reports'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Reports'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Settings'), findsNWidgets(2));
  });

  testWidgets('tutorial navigates across all tutorial screens', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({'tutorial_completed': false});
    await SettingsStore.instance.reload();
    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigation(
          firstName: 'Alex',
          gender: 'Prefer Not to Say',
          heightCm: 170,
          initialGoal: 8000,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.text('Welcome to Home').last, findsOneWidget);
    await tester.tap(find.text('Next').last);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Home Step Counter'), findsOneWidget);

    await tester.tap(find.text('Back').last);
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Home'), findsOneWidget);

    await tester.tap(find.text('Next').last);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Next').last);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Daily Goal').last, findsOneWidget);

    await tester.tap(find.text('Next').last);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Water Tracking'), findsOneWidget);

    await tester.tap(find.text('Next').last);
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Reports').last, findsOneWidget);

    await tester.tap(find.text('Next').last);
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Achievements').last, findsOneWidget);

    await tester.tap(find.text('Next').last);
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Walking Streak').last, findsOneWidget);

    await tester.tap(find.text('Next').last);
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Settings').last, findsOneWidget);

    await tester.tap(find.text('Finish'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Welcome to Home'), findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('tutorial close and skip complete immediately', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({'tutorial_completed': false});
    await SettingsStore.instance.reload();
    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigation(
          firstName: 'Alex',
          gender: 'Prefer Not to Say',
          heightCm: 170,
          initialGoal: 8000,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    await tester.tap(find.byTooltip('Close tutorial'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Welcome to Home'), findsNothing);

    SharedPreferences.setMockInitialValues({'tutorial_completed': false});
    await SettingsStore.instance.reload();
    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigation(
          firstName: 'Alex',
          gender: 'Prefer Not to Say',
          heightCm: 170,
          initialGoal: 8000,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tap(find.text('Skip'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Welcome to Home'), findsNothing);
  });

  testWidgets('replay tutorial starts from Home', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'tutorial_completed': true});
    await SettingsStore.instance.reload();
    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigation(
          firstName: 'Alex',
          gender: 'Prefer Not to Say',
          heightCm: 170,
          initialGoal: 8000,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Welcome to Home'), findsNothing);

    await SettingsStore.instance.replayTutorial();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Welcome to Home'), findsOneWidget);
  });
}
