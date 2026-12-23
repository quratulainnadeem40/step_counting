class ActivityRecord {
  const ActivityRecord({
    required this.date,
    required this.steps,
    required this.goal,
    required this.activeMinutes,
    this.hourlySteps = const {},
  });

  final DateTime date;
  final int steps;
  final int goal;
  final int activeMinutes;
  final Map<int, int> hourlySteps;

  bool get completed => steps >= goal;

  ActivityRecord copyWith({
    DateTime? date,
    int? steps,
    int? goal,
    int? activeMinutes,
    Map<int, int>? hourlySteps,
  }) {
    return ActivityRecord(
      date: date ?? this.date,
      steps: steps ?? this.steps,
      goal: goal ?? this.goal,
      activeMinutes: activeMinutes ?? this.activeMinutes,
      hourlySteps: hourlySteps ?? this.hourlySteps,
    );
  }

  Map<String, Object> toJson() => {
    'date': dateKey(date),
    'steps': steps,
    'goal': goal,
    'activeMinutes': activeMinutes,
    'hourlySteps': hourlySteps.map(
      (key, value) => MapEntry(key.toString(), value),
    ),
  };

  factory ActivityRecord.fromJson(Map<String, Object?> json) {
    final date = DateTime.parse(json['date'] as String);
    return ActivityRecord(
      date: date,
      steps: json['steps'] as int,
      goal: json['goal'] as int,
      activeMinutes: json['activeMinutes'] as int,
      hourlySteps: (json['hourlySteps'] as Map<String, Object?>? ?? {}).map(
        (key, value) => MapEntry(int.parse(key), value as int),
      ),
    );
  }

  static String dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
