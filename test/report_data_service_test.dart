import 'package:flutter_test/flutter_test.dart';
import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/services/report_data_service.dart';

void main() {
  test('summarizes actual daily records', () {
    final service = ReportDataService();
    final records = [
      ActivityRecord(
        date: DateTime(2026, 12, 20),
        steps: 8000,
        goal: 8000,
        activeMinutes: 80,
      ),
      ActivityRecord(
        date: DateTime(2026, 12, 21),
        steps: 4000,
        goal: 8000,
        activeMinutes: 40,
      ),
    ];

    final summary = service.summarize(
      records,
      ReportRange(start: DateTime(2026, 12, 20), end: DateTime(2026, 12, 21)),
      170,
    );

    expect(summary.steps, 12000);
    expect(summary.averageSteps, 6000);
    expect(summary.completedDays, 1);
    expect(summary.missedDays, 1);
    expect(summary.completionPercent, 50);
    expect(summary.bestDay?.steps, 8000);
    expect(summary.goalProgress, 0.75);
  });

  test('calories use profile weight', () {
    final service = ReportDataService();
    final records = [
      ActivityRecord(
        date: DateTime(2026, 12, 20),
        steps: 100,
        goal: 8000,
        activeMinutes: 1,
      ),
    ];

    final summary = service.summarize(
      records,
      ReportRange(start: DateTime(2026, 12, 20), end: DateTime(2026, 12, 20)),
      170,
      weightKg: 70,
    );

    expect(summary.calories, 4);
  });

  test('weekly range starts on Monday', () {
    final service = ReportDataService();
    final range = service.rangeFor(ReportPeriod.weekly, DateTime(2026, 12, 23));

    expect(range.start.weekday, DateTime.monday);
    expect(range.days, 7);
  });
}
