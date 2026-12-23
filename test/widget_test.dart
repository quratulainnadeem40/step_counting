import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:step_counting/main.dart';

void main() {
  testWidgets('welcome starts onboarding', (WidgetTester tester) async {
    await tester.pumpWidget(const StepTrackApp());

    expect(find.text('StepTrack'), findsOneWidget);
    expect(find.text('Every Step Counts'), findsOneWidget);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.text('Tell Us About Yourself'), findsOneWidget);
  });

  testWidgets('main navigation has exactly three tabs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: MainNavigation()));

    expect(find.byType(NavigationDestination), findsNWidgets(3));
    expect(find.text('Home'), findsNWidgets(2));

    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('Reports'), findsNWidgets(2));

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsNWidgets(2));
  });
}
