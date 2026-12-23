import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/screens/home/home_enhancement_widgets.dart';

void main() {
  test('activity grid maps real records and preserves missing dates', () {
    final today = DateTime(2026, 12, 24);
    final records = [
      ActivityRecord(date: today, steps: 130, goal: 8000, activeMinutes: 2),
      ActivityRecord(
        date: today.subtract(const Duration(days: 2)),
        steps: 0,
        goal: 8000,
        activeMinutes: 0,
      ),
    ];

    final days = buildActivityGridDays(records, today);

    expect(days, hasLength(28));
    expect(days.last.date, today);
    expect(days.last.isToday, isTrue);
    expect(days.last.hasRecord, isTrue);
    expect(days.last.steps, 130);
    expect(days.last.goal, 8000);
    expect(days[25].hasRecord, isTrue);
    expect(days[25].steps, 0);
    expect(days[24].hasRecord, isFalse);
    expect(days[24].steps, 0);
  });

  test('activity grid uses local date keys without generating records', () {
    final today = DateTime(2026, 12, 24);
    final dateWithTime = DateTime(2026, 12, 24, 18, 30);
    final days = buildActivityGridDays([
      ActivityRecord(
        date: dateWithTime,
        steps: 725,
        goal: 5000,
        activeMinutes: 8,
      ),
    ], today);

    expect(days.last.hasRecord, isTrue);
    expect(days.last.steps, 725);
    expect(days.where((day) => day.hasRecord), hasLength(1));
  });

  testWidgets('tapping an activity square reveals its recorded steps', (
    WidgetTester tester,
  ) async {
    final today = DateTime.now();
    final historicalDate = today.subtract(const Duration(days: 3));
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: Scaffold(
          body: ActivityGridCard(
            records: [
              ActivityRecord(
                date: historicalDate,
                steps: 725,
                goal: 5000,
                activeMinutes: 8,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final dateKey = ActivityRecord.dateKey(historicalDate);
    final steps = find.text('725');
    expect(steps, findsOneWidget);
    await tester.tap(find.ancestor(of: steps, matching: find.byType(InkWell)));
    await tester.pumpAndSettle();

    expect(find.text(dateKey), findsOneWidget);
    expect(find.text('725 steps'), findsOneWidget);
  });

  testWidgets('daily activity keeps older weeks accessible by swiping', (
    WidgetTester tester,
  ) async {
    final today = DateTime.now();
    final recentDate = today.subtract(const Duration(days: 3));
    final olderDate = today.subtract(const Duration(days: 8));
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: Scaffold(
          body: ActivityGridCard(
            records: [
              ActivityRecord(
                date: recentDate,
                steps: 725,
                goal: 5000,
                activeMinutes: 8,
              ),
              ActivityRecord(
                date: olderDate,
                steps: 130,
                goal: 5000,
                activeMinutes: 2,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('725'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(600, 0));
    await tester.pumpAndSettle();

    final olderSteps = find.text('130');
    expect(olderSteps, findsOneWidget);
    await tester.tap(
      find.ancestor(of: olderSteps, matching: find.byType(InkWell)),
    );
    await tester.pumpAndSettle();
    expect(find.text(ActivityRecord.dateKey(olderDate)), findsOneWidget);
  });

  testWidgets('last seven days card renders the updated activity summary', (
    WidgetTester tester,
  ) async {
    final today = DateTime.now();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SevenDayChartCard(
            records: [
              ActivityRecord(
                date: today,
                steps: 68,
                goal: 100,
                activeMinutes: 2,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('68'), findsOneWidget);
    expect(find.text('9.7 steps/day'), findsOneWidget);
    expect(find.text('1 active day'), findsOneWidget);
  });
}
