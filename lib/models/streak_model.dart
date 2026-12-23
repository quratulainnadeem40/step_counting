class StreakHistoryRecord {
  const StreakHistoryRecord({
    required this.startDate,
    required this.endDate,
    required this.duration,
    required this.isActive,
  });

  final DateTime startDate;
  final DateTime endDate;
  final int duration;
  final bool isActive;

  Map<String, Object?> toJson() => {
    'startDate': startDate.toIso8601String(),
    'endDate': endDate.toIso8601String(),
    'duration': duration,
    'isActive': isActive,
  };

  factory StreakHistoryRecord.fromJson(Map<String, Object?> json) {
    return StreakHistoryRecord(
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: DateTime.parse(json['endDate'] as String),
      duration: json['duration'] as int,
      isActive: json['isActive'] as bool,
    );
  }
}

class StreakModel {
  const StreakModel({
    required this.currentStreak,
    required this.longestStreak,
    required this.lastCompletedDate,
    required this.streakHistory,
    required this.milestoneProgress,
  });

  final int currentStreak;
  final int longestStreak;
  final DateTime? lastCompletedDate;
  final List<StreakHistoryRecord> streakHistory;
  final Map<int, int> milestoneProgress;

  int get nextMilestone {
    const milestones = [3, 7, 14, 21, 30, 60, 100];
    for (final milestone in milestones) {
      if (currentStreak < milestone) return milestone;
    }
    return 100;
  }

  Map<String, Object?> toJson() => {
    'currentStreak': currentStreak,
    'longestStreak': longestStreak,
    'lastCompletedDate': lastCompletedDate?.toIso8601String(),
    'streakHistory': streakHistory.map((record) => record.toJson()).toList(),
    'milestoneProgress': milestoneProgress.map(
      (key, value) => MapEntry(key.toString(), value),
    ),
  };

  factory StreakModel.fromJson(Map<String, Object?> json) {
    final history = (json['streakHistory'] as List<Object?>? ?? [])
        .whereType<Map<String, Object?>>()
        .map(StreakHistoryRecord.fromJson)
        .toList();
    final progress = (json['milestoneProgress'] as Map<String, Object?>? ?? {})
        .map((key, value) => MapEntry(int.parse(key), value as int));
    return StreakModel(
      currentStreak: json['currentStreak'] as int,
      longestStreak: json['longestStreak'] as int,
      lastCompletedDate: json['lastCompletedDate'] == null
          ? null
          : DateTime.parse(json['lastCompletedDate'] as String),
      streakHistory: history,
      milestoneProgress: progress,
    );
  }
}
