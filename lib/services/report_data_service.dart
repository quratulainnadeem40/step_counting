import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/services/activity_calculations.dart';

enum ReportPeriod { daily, weekly, monthly }

class ReportRange {
  const ReportRange({required this.start, required this.end});

  final DateTime start;
  final DateTime end;

  int get days => end.difference(start).inDays + 1;
}

class ReportSummary {
  const ReportSummary({
    required this.records,
    required this.range,
    required this.heightCm,
    required this.weightKg,
    required this.steps,
    required this.averageSteps,
    required this.distanceKm,
    required this.calories,
    required this.activeMinutes,
    required this.completedDays,
    required this.missedDays,
    required this.completionPercent,
    required this.bestDay,
    required this.currentStreak,
    required this.longestStreak,
    required this.totalGoals,
  });

  final List<ActivityRecord> records;
  final ReportRange range;
  final double heightCm;
  final double weightKg;
  final int steps;
  final int averageSteps;
  final double distanceKm;
  final int calories;
  final int activeMinutes;
  final int completedDays;
  final int missedDays;
  final int completionPercent;
  final ActivityRecord? bestDay;
  final int currentStreak;
  final int longestStreak;
  final int totalGoals;

  double get goalProgress => ActivityCalculations.goalProgress(
    records.map((record) => (steps: record.steps, goal: record.goal)).toList(),
  );

  double distanceForSteps(int steps) =>
      ActivityCalculations.distanceKm(steps: steps, heightCm: heightCm);

  int caloriesForSteps(int steps, int activeMinutes) =>
      ActivityCalculations.estimatedCalories(
        steps: steps,
        weightKg: weightKg,
        activeMinutes: activeMinutes,
      );
}

class ReportDataService {
  ReportRange rangeFor(
    ReportPeriod period,
    DateTime selectedDate, {
    ReportRange? customRange,
  }) {
    if (customRange != null) return customRange;
    final date = _day(selectedDate);
    switch (period) {
      case ReportPeriod.daily:
        return ReportRange(start: date, end: date);
      case ReportPeriod.weekly:
        final start = date.subtract(Duration(days: date.weekday - 1));
        return ReportRange(
          start: start,
          end: start.add(const Duration(days: 6)),
        );
      case ReportPeriod.monthly:
        final start = DateTime(date.year, date.month);
        final end = DateTime(date.year, date.month + 1, 0);
        return ReportRange(start: start, end: end);
    }
  }

  ReportSummary summarize(
    List<ActivityRecord> allRecords,
    ReportRange range,
    double heightCm, {
    double weightKg = 70,
  }) {
    final records = allRecords.where((record) {
      final date = _day(record.date);
      return !date.isBefore(range.start) && !date.isAfter(range.end);
    }).toList()..sort((a, b) => a.date.compareTo(b.date));

    final steps = records.fold<int>(0, (sum, record) => sum + record.steps);
    final average = records.isEmpty ? 0 : (steps / records.length).round();
    final distance = records.fold<double>(
      0,
      (sum, record) =>
          sum +
          ActivityCalculations.distanceKm(
            steps: record.steps,
            heightCm: heightCm,
          ),
    );
    final calories = records.fold<int>(
      0,
      (sum, record) =>
          sum +
          ActivityCalculations.estimatedCalories(
            steps: record.steps,
            weightKg: weightKg,
            activeMinutes: record.activeMinutes,
          ),
    );
    final activeMinutes = records.fold<int>(
      0,
      (sum, record) => sum + record.activeMinutes,
    );
    final completed = records.where((record) => record.completed).length;
    final missed = records.length - completed;
    final completionPercent = records.isEmpty
        ? 0
        : (completed / records.length * 100).round();
    ActivityRecord? best;
    for (final record in records) {
      if (best == null || record.steps > best.steps) best = record;
    }

    final streaks = _streaks(allRecords);
    return ReportSummary(
      records: records,
      range: range,
      heightCm: heightCm,
      weightKg: weightKg,
      steps: steps,
      averageSteps: average,
      distanceKm: distance,
      calories: calories,
      activeMinutes: activeMinutes,
      completedDays: completed,
      missedDays: missed,
      completionPercent: completionPercent,
      bestDay: best,
      currentStreak: streaks.$1,
      longestStreak: streaks.$2,
      totalGoals: allRecords.where((record) => record.completed).length,
    );
  }

  (int, int) _streaks(List<ActivityRecord> records) {
    final completedDates = records
        .where((record) => record.completed)
        .map((record) => _day(record.date))
        .toSet();
    if (completedDates.isEmpty) return (0, 0);

    var longest = 0;
    var running = 0;
    var previous = DateTime(1900);
    final sorted = completedDates.toList()..sort();
    for (final date in sorted) {
      if (date == DateTime(previous.year, previous.month, previous.day + 1)) {
        running++;
      } else {
        running = 1;
      }
      if (running > longest) longest = running;
      previous = date;
    }

    var current = 0;
    var cursor = _day(DateTime.now());
    while (completedDates.contains(cursor)) {
      current++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return (current, longest);
  }

  DateTime _day(DateTime date) => DateTime(date.year, date.month, date.day);
}
