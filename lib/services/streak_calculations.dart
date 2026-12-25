import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/models/streak_model.dart';
import 'package:step_counting/services/streak_repository.dart';

class StreakCalculations {
  const StreakCalculations._();

  static Future<StreakModel> calculate(List<ActivityRecord> records) async {
    final completed =
        records
            .where((record) => record.completed)
            .map((record) => _day(record.date))
            .toSet()
            .toList()
          ..sort();
    final saved = await StreakRepository().getModel();
    final runs = _runs(completed);
    final today = _day(DateTime.now());
    final currentRun = runs.isEmpty || runs.last.endDate != today
        ? null
        : runs.last;
    final current = currentRun?.duration ?? 0;
    final longest = runs.fold<int>(
      0,
      (value, run) => run.duration > value ? run.duration : value,
    );
    final history = <StreakHistoryRecord>[
      ...runs.map(
        (run) => StreakHistoryRecord(
          startDate: run.startDate,
          endDate: run.endDate,
          duration: run.duration,
          isActive: run.endDate == today,
        ),
      ),
      ...?saved?.streakHistory,
    ];
    final uniqueHistory = <String, StreakHistoryRecord>{};
    for (final record in history) {
      uniqueHistory['${record.startDate.toIso8601String()}-${record.endDate.toIso8601String()}'] =
          record;
    }
    final sortedHistory = uniqueHistory.values.toList()
      ..sort((a, b) => b.endDate.compareTo(a.endDate));
    final model = StreakModel(
      currentStreak: current,
      longestStreak: longest > (saved?.longestStreak ?? 0)
          ? longest
          : saved?.longestStreak ?? 0,
      lastCompletedDate: completed.isEmpty ? null : completed.last,
      streakHistory: sortedHistory,
      milestoneProgress: {
        for (final milestone in [3, 7, 14, 21, 30, 60, 100]) milestone: current,
      },
    );
    await StreakRepository().saveModel(model);
    return model;
  }

  static List<StreakHistoryRecord> _runs(List<DateTime> dates) {
    if (dates.isEmpty) return [];
    final runs = <StreakHistoryRecord>[];
    var start = dates.first;
    var end = dates.first;
    for (var index = 1; index < dates.length; index++) {
      final date = dates[index];
      if (date == DateTime(end.year, end.month, end.day + 1)) {
        end = date;
      } else {
        runs.add(
          StreakHistoryRecord(
            startDate: start,
            endDate: end,
            duration: _calendarDuration(start, end),
            isActive: false,
          ),
        );
        start = date;
        end = date;
      }
    }
    runs.add(
      StreakHistoryRecord(
        startDate: start,
        endDate: end,
        duration: _calendarDuration(start, end),
        isActive: false,
      ),
    );
    return runs;
  }

  static DateTime _day(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static int _calendarDuration(DateTime start, DateTime end) =>
      DateTime.utc(
        end.year,
        end.month,
        end.day,
      ).difference(DateTime.utc(start.year, start.month, start.day)).inDays +
      1;
}
