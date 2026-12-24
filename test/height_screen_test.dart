import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:step_counting/main.dart';

void main() {
  testWidgets('gender screen uses matching male and female person icons', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GenderScreen(
            selected: '',
            onSelected: (_) {},
            onContinue: () {},
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.man_rounded), findsOneWidget);
    expect(find.byIcon(Icons.woman_rounded), findsOneWidget);
  });

  testWidgets(
    'height screen displays feet and inches instead of decimal inches',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HeightScreen(
              heightCm: 170,
              inCm: false,
              onUnitChanged: (_) {},
              onChanged: (_) {},
              onContinue: () {},
            ),
          ),
        ),
      );

      expect(find.text('5 ft 7 in'), findsOneWidget);
      expect(find.text('66.9'), findsNothing);
    },
  );
}
