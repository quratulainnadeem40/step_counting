import 'package:step_counting/models/achievement_model.dart';
import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/models/walking_session.dart';
import 'package:step_counting/models/weight_record.dart';
import 'package:step_counting/services/achievement_repository.dart';
import 'package:step_counting/services/activity_calculations.dart';
import 'package:step_counting/services/settings_store.dart';

class AchievementCalculations {
  const AchievementCalculations._();

  static Future<List<AchievementModel>> calculate({
    required List<ActivityRecord> records,
    required List<WalkingSession> sessions,
    required Map<DateTime, int> waterLogs,
    required List<WeightRecord> weightRecords,
    required double heightCm,
    required double currentWeightKg,
  }) async {
    final sorted = [...records]..sort((a, b) => a.date.compareTo(b.date));
    final completed = sorted.where((record) => record.completed).toList();
    final active = sorted.where((record) => record.steps > 0).toList();
    final bestSteps = sorted.isEmpty
        ? 0
        : sorted.map((record) => record.steps).reduce((a, b) => a > b ? a : b);
    final best = sorted.isEmpty
        ? null
        : sorted.reduce((a, b) => a.steps > b.steps ? a : b);
    final maxCombo = _maxCombo(completed);
    final totalWater = waterLogs.values.fold<int>(
      0,
      (sum, value) => sum + value,
    );
    final currentUnit = SettingsStore.instance.value.distanceUnit;
    final distanceMeters = sorted.fold<double>(
      0,
      (sum, record) =>
          sum +
          ActivityCalculations.distanceKm(
                steps: record.steps,
                heightCm: heightCm,
              ) *
              1000,
    );
    final distanceProgress = currentUnit == DistanceUnit.miles
        ? (distanceMeters / 1609.344 * 10).round()
        : distanceMeters.round();
    final weightCount = weightRecords.isEmpty && currentWeightKg > 0
        ? 1
        : weightRecords.length;
    final unlocks = await AchievementRepository().getUnlocks();
    final achievements = <AchievementModel>[];

    void add({
      required String id,
      required String title,
      required String description,
      required AchievementCategory category,
      required String requirement,
      required int current,
      required int target,
      required DateTime? unlockDate,
      required int icon,
    }) {
      final unlocked = current >= target;
      final persisted = unlocks[id];
      final at = unlocked ? unlockDate ?? persisted : null;
      if (unlocked && at != null) unlocks[id] = at;
      achievements.add(
        AchievementModel(
          id: id,
          title: title,
          description: description,
          category: category,
          requirement: requirement,
          currentProgress: current,
          targetProgress: target,
          isUnlocked: unlocked,
          unlockedAt: at,
          icon: icon,
        ),
      );
    }

    for (final threshold in [3000, 7000, 10000, 14000, 20000, 30000]) {
      add(
        id: 'daily_$threshold',
        title: _compactSteps(threshold),
        description: 'Complete $threshold steps in one day.',
        category: AchievementCategory.dailySteps,
        requirement: 'Reach $threshold steps on a single day.',
        current: bestSteps,
        target: threshold,
        unlockDate: _firstRecordDate(
          sorted,
          (record) => record.steps >= threshold,
        ),
        icon: 0,
      );
    }
    for (final threshold in [3, 7, 14, 21, 50, 100]) {
      add(
        id: 'combo_$threshold',
        title: '${threshold}X Goal Days',
        description: 'Complete your daily goal on consecutive days.',
        category: AchievementCategory.comboDays,
        requirement: 'Complete $threshold consecutive goal days.',
        current: maxCombo,
        target: threshold,
        unlockDate: _comboUnlockDate(completed, threshold),
        icon: 1,
      );
    }
    for (final threshold in [7, 14, 30, 60, 100, 180]) {
      add(
        id: 'active_$threshold',
        title: '$threshold Active Days',
        description: 'Record activity on $threshold different days.',
        category: AchievementCategory.totalDays,
        requirement: 'Save activity on $threshold days.',
        current: active.length,
        target: threshold,
        unlockDate: active.length >= threshold
            ? active[threshold - 1].date
            : null,
        icon: 2,
      );
    }
    for (final milesTenths in [30, 56, 120, 260, 600, 1350]) {
      final target = currentUnit == DistanceUnit.miles
          ? milesTenths
          : (milesTenths / 10 * 1609.344).round();
      final label = milesTenths == 56
          ? '5.6'
          : (milesTenths / 10).toStringAsFixed(milesTenths % 10 == 0 ? 0 : 1);
      add(
        id: 'distance_$milesTenths',
        title: '$label ${currentUnit == DistanceUnit.miles ? 'Miles' : 'Km'}',
        description:
            'Walk a cumulative distance of $label '
            '${currentUnit == DistanceUnit.miles ? 'miles' : 'kilometers'}.',
        category: AchievementCategory.distance,
        requirement:
            'Reach $label cumulative '
            '${currentUnit == DistanceUnit.miles ? 'miles' : 'kilometers'}.',
        current: distanceProgress,
        target: target,
        unlockDate: _distanceUnlockDate(sorted, heightCm, target, currentUnit),
        icon: 3,
      );
    }
    final major = [
      (
        id: 'first_goal',
        title: 'First Goal Completed',
        current: completed.isEmpty ? 0 : 1,
        target: 1,
        unlock: completed.isEmpty ? null : completed.first.date,
        description: 'Complete your first daily step goal.',
        requirement: 'Reach your daily goal once.',
      ),
      (
        id: 'first_session',
        title: 'First Walking Session',
        current: sessions.isEmpty ? 0 : 1,
        target: 1,
        unlock: sessions.isEmpty
            ? null
            : sessions
                  .map((session) => session.startedAt)
                  .reduce((a, b) => a.isBefore(b) ? a : b),
        description: 'Save your first verified walking session.',
        requirement: 'Complete and save one walking session.',
      ),
      (
        id: 'walking_champion',
        title: 'Walking Champion',
        current: bestSteps >= 20000 ? 1 : 0,
        target: 1,
        unlock: _firstRecordDate(sorted, (record) => record.steps >= 20000),
        description: 'Record a 20K-step day.',
        requirement: 'Reach 20,000 steps in one day.',
      ),
      (
        id: 'consistent_walker',
        title: 'Consistent Walker',
        current: active.length >= 30 ? 1 : 0,
        target: 1,
        unlock: active.length >= 30 ? active[29].date : null,
        description: 'Record activity on 30 different days.',
        requirement: 'Save 30 active days.',
      ),
      (
        id: 'personal_record',
        title: 'Personal Record',
        current: best == null ? 0 : 1,
        target: 1,
        unlock: best?.date,
        description: 'Record your first personal step best.',
        requirement: 'Save one recorded walking day.',
      ),
      (
        id: 'monthly_progress',
        title: 'Monthly Progress Milestone',
        current: completed.length >= 30 ? 1 : 0,
        target: 1,
        unlock: completed.length >= 30 ? completed[29].date : null,
        description: 'Complete 30 daily goals.',
        requirement: 'Reach your daily goal 30 times.',
      ),
    ];
    for (final item in major) {
      add(
        id: item.id,
        title: item.title,
        description: item.description,
        category: AchievementCategory.majorMilestones,
        requirement: item.requirement,
        current: item.current,
        target: item.target,
        unlockDate: item.unlock,
        icon: 4,
      );
    }
    for (final threshold in [3, 10, 20, 50, 100, 200]) {
      add(
        id: 'water_$threshold',
        title: 'Log Water $threshold Times',
        description: 'Record $threshold separate water logs.',
        category: AchievementCategory.drinkingTimes,
        requirement: 'Log water $threshold times.',
        current: totalWater,
        target: threshold,
        unlockDate: _waterUnlockDate(waterLogs, threshold),
        icon: 5,
      );
    }
    for (final threshold in [1, 10, 20, 30]) {
      final titles = {
        1: 'First Weight Record',
        10: 'Regular Progress Tracking',
        20: '20 Weight Records',
        30: '30 Weight Records',
      };
      add(
        id: 'weight_$threshold',
        title: titles[threshold]!,
        description: 'Save a healthy weight tracking record.',
        category: AchievementCategory.weightMilestones,
        requirement: 'Record your weight $threshold times.',
        current: weightCount,
        target: threshold,
        unlockDate: weightRecords.length >= threshold
            ? weightRecords[threshold - 1].date
            : null,
        icon: 6,
      );
    }
    await AchievementRepository().saveUnlocks(unlocks);
    return achievements;
  }

  static int _maxCombo(List<ActivityRecord> completed) {
    var max = 0;
    var running = 0;
    DateTime? previous;
    for (final record in completed) {
      final date = _day(record.date);
      if (previous != null && date.difference(previous).inDays == 1) {
        running++;
      } else {
        running = 1;
      }
      max = running > max ? running : max;
      previous = date;
    }
    return max;
  }

  static DateTime? _comboUnlockDate(
    List<ActivityRecord> completed,
    int threshold,
  ) {
    var running = 0;
    DateTime? previous;
    for (final record in completed) {
      final date = _day(record.date);
      running = previous != null && date.difference(previous).inDays == 1
          ? running + 1
          : 1;
      if (running >= threshold) return date;
      previous = date;
    }
    return null;
  }

  static DateTime? _firstRecordDate(
    List<ActivityRecord> records,
    bool Function(ActivityRecord) predicate,
  ) {
    for (final record in records) {
      if (predicate(record)) return record.date;
    }
    return null;
  }

  static DateTime? _distanceUnlockDate(
    List<ActivityRecord> records,
    double heightCm,
    int target,
    DistanceUnit unit,
  ) {
    var distance = 0.0;
    for (final record in records) {
      distance += ActivityCalculations.distanceKm(
        steps: record.steps,
        heightCm: heightCm,
      );
      final progress = unit == DistanceUnit.miles
          ? distance / 1.609344 * 10
          : distance * 1000;
      if (progress >= target) return record.date;
    }
    return null;
  }

  static DateTime? _waterUnlockDate(
    Map<DateTime, int> waterLogs,
    int threshold,
  ) {
    var count = 0;
    final dates = waterLogs.keys.toList()..sort();
    for (final date in dates) {
      count += waterLogs[date] ?? 0;
      if (count >= threshold) return date;
    }
    return null;
  }

  static DateTime _day(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static String _compactSteps(int steps) =>
      steps >= 1000 ? '${steps ~/ 1000}K Steps' : '$steps Steps';
}
