import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/services/report_data_service.dart';

class ActivityChartPoint {
  const ActivityChartPoint({
    required this.label,
    required this.date,
    required this.steps,
    required this.goal,
  });

  final String label;
  final DateTime date;
  final int steps;
  final int goal;
}

List<ActivityChartPoint> buildActivityChartPoints({
  required ReportPeriod period,
  required DateTime selectedDate,
  required ReportRange range,
  required List<ActivityRecord> records,
}) {
  if (period == ReportPeriod.daily) {
    final record = _recordForDate(records, selectedDate);
    return List.generate(24, (hour) {
      return ActivityChartPoint(
        label: '${hour.toString().padLeft(2, '0')}:00',
        date: selectedDate,
        steps: record?.hourlySteps[hour] ?? 0,
        goal: record?.goal ?? 0,
      );
    });
  }

  final points = <ActivityChartPoint>[];
  var date = _day(range.start);
  final end = _day(range.end);
  while (!date.isAfter(end)) {
    final record = _recordForDate(records, date);
    points.add(
      ActivityChartPoint(
        label: period == ReportPeriod.weekly
            ? const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][date.weekday - 1]
            : date.day.toString(),
        date: date,
        steps: record?.steps ?? 0,
        goal: record?.goal ?? 0,
      ),
    );
    date = date.add(const Duration(days: 1));
  }
  return points;
}

ActivityRecord? _recordForDate(List<ActivityRecord> records, DateTime date) {
  final key = ActivityRecord.dateKey(date);
  for (final record in records) {
    if (ActivityRecord.dateKey(record.date) == key) return record;
  }
  return null;
}

DateTime _day(DateTime date) => DateTime(date.year, date.month, date.day);
