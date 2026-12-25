import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/models/streak_model.dart';
import 'package:step_counting/models/weight_record.dart';
import 'package:step_counting/services/activity_analytics.dart';
import 'package:step_counting/services/achievement_calculations.dart';
import 'package:step_counting/services/report_data_service.dart';
import 'package:step_counting/services/streak_calculations.dart';
import 'package:step_counting/services/streak_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('streak calculation uses consecutive completed days', () async {
    final today = DateTime.now();
    final records = [
      ActivityRecord(date: today, steps: 10000, goal: 8000, activeMinutes: 100),
      ActivityRecord(
        date: today.subtract(const Duration(days: 1)),
        steps: 9000,
        goal: 8000,
        activeMinutes: 90,
      ),
      ActivityRecord(
        date: today.subtract(const Duration(days: 2)),
        steps: 8000,
        goal: 8000,
        activeMinutes: 80,
      ),
    ];

    final streak = await StreakCalculations.calculate(records);

    expect(streak.currentStreak, 3);
    expect(streak.longestStreak, 3);
    expect(streak.streakHistory.first.duration, 3);
    expect((await StreakRepository().getModel())?.currentStreak, 3);
  });

  test(
    'streaks use calendar dates across a daylight-saving boundary',
    () async {
      final dates = [
        DateTime(2026, 3, 7),
        DateTime(2026, 3, 8),
        DateTime(2026, 3, 9),
      ];
      final records = dates
          .map(
            (date) => ActivityRecord(
              date: date,
              steps: 8000,
              goal: 8000,
              activeMinutes: 80,
            ),
          )
          .toList();

      final streak = await StreakCalculations.calculate(records);
      final homeStreak = ActivityAnalytics().streaks(records);
      final report = ReportDataService().summarize(
        records,
        ReportRange(start: dates.first, end: dates.last),
        170,
      );

      expect(streak.longestStreak, 3);
      expect(homeStreak.$2, 3);
      expect(report.longestStreak, 3);
    },
  );

  test(
    'a missed day clears current streak but keeps historical longest',
    () async {
      final today = DateTime.now();
      final records = [
        ActivityRecord(
          date: today.subtract(const Duration(days: 1)),
          steps: 8000,
          goal: 8000,
          activeMinutes: 80,
        ),
        ActivityRecord(
          date: today.subtract(const Duration(days: 2)),
          steps: 8000,
          goal: 8000,
          activeMinutes: 80,
        ),
      ];

      final streak = await StreakCalculations.calculate(records);

      expect(streak.currentStreak, 0);
      expect(streak.longestStreak, 2);
    },
  );

  test('streak calculation preserves a permanent longest record', () async {
    await StreakRepository().saveModel(
      const StreakModel(
        currentStreak: 0,
        longestStreak: 30,
        lastCompletedDate: null,
        streakHistory: [],
        milestoneProgress: {},
      ),
    );
    final today = DateTime.now();
    final records = [
      ActivityRecord(date: today, steps: 10000, goal: 8000, activeMinutes: 100),
    ];

    final streak = await StreakCalculations.calculate(records);

    expect(streak.longestStreak, 30);
  });

  test('achievement calculation unlocks from real saved records', () async {
    final date = DateTime(2026, 12, 20);
    final achievements = await AchievementCalculations.calculate(
      records: [
        ActivityRecord(
          date: date,
          steps: 10000,
          goal: 8000,
          activeMinutes: 100,
        ),
      ],
      sessions: const [],
      waterLogs: {date: 3},
      weightRecords: [WeightRecord(date: date, weightKg: 70)],
      heightCm: 170,
      currentWeightKg: 70,
    );

    final daily = achievements.singleWhere(
      (achievement) => achievement.id == 'daily_10000',
    );
    final water = achievements.singleWhere(
      (achievement) => achievement.id == 'water_3',
    );
    final weight = achievements.singleWhere(
      (achievement) => achievement.id == 'weight_1',
    );

    expect(daily.isUnlocked, isTrue);
    expect(daily.unlockedAt, date);
    expect(water.isUnlocked, isTrue);
    expect(water.unlockedAt, date);
    expect(weight.isUnlocked, isTrue);
  });
}
