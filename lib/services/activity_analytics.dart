import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/models/walking_session.dart';

class ActivityAnalytics {
  (int, int) streaks(List<ActivityRecord> records) {
    final completed = records
        .where((record) => record.completed)
        .map((record) => _day(record.date))
        .toSet();
    if (completed.isEmpty) return (0, 0);
    var longest = 0;
    var running = 0;
    DateTime? previous;
    final sorted = completed.toList()..sort();
    for (final date in sorted) {
      if (previous != null &&
          date == DateTime(previous.year, previous.month, previous.day + 1)) {
        running++;
      } else {
        running = 1;
      }
      longest = running > longest ? running : longest;
      previous = date;
    }
    var current = 0;
    var cursor = _day(DateTime.now());
    while (completed.contains(cursor)) {
      current++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return (current, longest);
  }

  ActivityRecord? personalBest(List<ActivityRecord> records) {
    ActivityRecord? best;
    for (final record in records) {
      if (best == null || record.steps > best.steps) best = record;
    }
    return best;
  }

  int averageDuration(List<ActivityRecord> records) {
    if (records.isEmpty) return 0;
    return records.fold<int>(0, (sum, record) => sum + record.activeMinutes) ~/
        records.length;
  }

  int averageSessionDuration(List<WalkingSession> sessions) {
    if (sessions.isEmpty) return 0;
    return sessions.fold<int>(
          0,
          (sum, session) => sum + session.activeMinutes,
        ) ~/
        sessions.length;
  }

  List<ActivityRecord> lastSevenDays(List<ActivityRecord> records) {
    final today = _day(DateTime.now());
    final start = today.subtract(const Duration(days: 6));
    return records.where((record) {
      final date = _day(record.date);
      return !date.isBefore(start) && !date.isAfter(today);
    }).toList()..sort((a, b) => a.date.compareTo(b.date));
  }

  (int, int) monthlyComparison(List<ActivityRecord> records) {
    final now = DateTime.now();
    final currentStart = DateTime(now.year, now.month);
    final currentEnd = DateTime(now.year, now.month + 1, 0);
    final previousStart = DateTime(now.year, now.month - 1);
    final previousEnd = DateTime(now.year, now.month, 0);
    var current = 0;
    var previous = 0;
    for (final record in records) {
      final date = _day(record.date);
      if (!date.isBefore(currentStart) && !date.isAfter(currentEnd)) {
        current += record.steps;
      }
      if (!date.isBefore(previousStart) && !date.isAfter(previousEnd)) {
        previous += record.steps;
      }
    }
    return (current, previous);
  }

  List<String> insights(List<ActivityRecord> records) {
    if (records.isEmpty) {
      return ['Start walking to unlock personal activity insights.'];
    }
    final sorted = records.toList()..sort((a, b) => a.date.compareTo(b.date));
    final recent = sorted.length > 7
        ? sorted.sublist(sorted.length - 7)
        : sorted;
    final average =
        recent.fold<int>(0, (sum, record) => sum + record.steps) ~/
        recent.length;
    final completed = recent.where((record) => record.completed).length;
    final messages = <String>[
      'Your recent recorded average is $average steps per day.',
    ];
    if (completed > 0) {
      messages.add(
        '$completed of your last ${recent.length} recorded days reached the goal.',
      );
    } else {
      messages.add('Your next completed goal will begin a new streak.');
    }
    return messages;
  }

  DateTime _day(DateTime date) => DateTime(date.year, date.month, date.day);
}
