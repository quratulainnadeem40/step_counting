import 'package:step_counting/models/activity_record.dart';

enum AchievementCategory {
  dailySteps,
  comboDays,
  totalDays,
  distance,
  majorMilestones,
  drinkingTimes,
  weightMilestones,
}

enum GoalCompletionKind { steps, water }

class GoalCompletionModel {
  const GoalCompletionModel({
    required this.kind,
    required this.date,
    required this.goal,
    required this.progress,
    required this.completedAt,
  });

  final GoalCompletionKind kind;
  final DateTime date;
  final int goal;
  final int progress;
  final DateTime completedAt;

  String get id => '${kind.name}_${ActivityRecord.dateKey(date)}_$goal';

  Map<String, Object> toJson() => {
    'kind': kind.name,
    'date': ActivityRecord.dateKey(date),
    'goal': goal,
    'progress': progress,
    'completedAt': completedAt.toIso8601String(),
  };

  factory GoalCompletionModel.fromJson(Map<String, Object?> json) {
    return GoalCompletionModel(
      kind: GoalCompletionKind.values.byName(json['kind'] as String),
      date: DateTime.parse(json['date'] as String),
      goal: json['goal'] as int,
      progress: json['progress'] as int,
      completedAt: DateTime.parse(json['completedAt'] as String),
    );
  }
}

class AchievementModel {
  const AchievementModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.requirement,
    required this.currentProgress,
    required this.targetProgress,
    required this.isUnlocked,
    this.unlockedAt,
    this.icon = 0,
  });

  final String id;
  final String title;
  final String description;
  final AchievementCategory category;
  final String requirement;
  final int currentProgress;
  final int targetProgress;
  final bool isUnlocked;
  final DateTime? unlockedAt;
  final int icon;

  double get progressPercent => targetProgress <= 0
      ? 0
      : (currentProgress / targetProgress).clamp(0.0, 1.0);

  AchievementModel copyWith({
    int? currentProgress,
    bool? isUnlocked,
    DateTime? unlockedAt,
  }) {
    return AchievementModel(
      id: id,
      title: title,
      description: description,
      category: category,
      requirement: requirement,
      currentProgress: currentProgress ?? this.currentProgress,
      targetProgress: targetProgress,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedAt: unlockedAt ?? this.unlockedAt,
      icon: icon,
    );
  }
}
