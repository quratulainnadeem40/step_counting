import 'package:flutter_test/flutter_test.dart';
import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/services/activity_chart_data.dart';
import 'package:step_counting/services/report_data_service.dart';

void main() {
  test('daily chart uses actual hourly records and zero for missing hours', () {
    final date = DateTime(2026, 12, 24);
    final points = buildActivityChartPoints(
      period: ReportPeriod.daily,
      selectedDate: date,
      range: ReportRange(start: date, end: date),
      records: [
        ActivityRecord(
          date: date,
          steps: 130,
          goal: 8000,
          activeMinutes: 2,
          hourlySteps: const {3: 130},
        ),
      ],
    );

    expect(points, hasLength(24));
    expect(points[3].steps, 130);
    expect(points[4].steps, 0);
    expect(points[3].goal, 8000);
  });

  test('weekly chart maps actual dates and leaves missing dates at zero', () {
    final monday = DateTime(2026, 12, 21);
    final records = [
      ActivityRecord(date: monday, steps: 450, goal: 5000, activeMinutes: 5),
      ActivityRecord(
        date: monday.add(const Duration(days: 2)),
        steps: 0,
        goal: 5000,
        activeMinutes: 0,
      ),
    ];

    final points = buildActivityChartPoints(
      period: ReportPeriod.weekly,
      selectedDate: monday,
      range: ReportRange(
        start: monday,
        end: monday.add(const Duration(days: 6)),
      ),
      records: records,
    );

    expect(points, hasLength(7));
    expect(points[0].steps, 450);
    expect(points[1].steps, 0);
    expect(points[2].steps, 0);
    expect(points[3].goal, 0);
  });

  test('monthly chart includes every selected date', () {
    final start = DateTime(2026, 12, 1);
    final points = buildActivityChartPoints(
      period: ReportPeriod.monthly,
      selectedDate: start,
      range: ReportRange(start: start, end: DateTime(2026, 12, 31)),
      records: const [],
    );

    expect(points, hasLength(31));
    expect(points.first.date, start);
    expect(points.last.date, DateTime(2026, 12, 31));
    expect(points.every((point) => point.steps == 0), isTrue);
  });

  test('empty daily records map to zero activity without invented goals', () {
    final date = DateTime(2026, 12, 24);
    final points = buildActivityChartPoints(
      period: ReportPeriod.daily,
      selectedDate: date,
      range: ReportRange(start: date, end: date),
      records: const [],
    );

    expect(points, hasLength(24));
    expect(points.every((point) => point.steps == 0), isTrue);
    expect(points.every((point) => point.goal == 0), isTrue);
  });
}
