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
}
