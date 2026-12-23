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
}
