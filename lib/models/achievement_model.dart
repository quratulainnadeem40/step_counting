enum AchievementCategory {
  dailySteps,
  comboDays,
  totalDays,
  distance,
  majorMilestones,
  drinkingTimes,
  weightMilestones,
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

  double get progressPercent =>
      targetProgress <= 0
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
