class WalkingSession {
  const WalkingSession({
    required this.id,
    required this.startedAt,
    required this.finishedAt,
    required this.steps,
    required this.activeMinutes,
  });

  final String id;
  final DateTime startedAt;
  final DateTime finishedAt;
  final int steps;
  final int activeMinutes;

  Map<String, Object> toJson() => {
    'id': id,
    'startedAt': startedAt.toIso8601String(),
    'finishedAt': finishedAt.toIso8601String(),
    'steps': steps,
    'activeMinutes': activeMinutes,
  };

  factory WalkingSession.fromJson(Map<String, Object?> json) {
    return WalkingSession(
      id: json['id'] as String,
      startedAt: DateTime.parse(json['startedAt'] as String),
      finishedAt: DateTime.parse(json['finishedAt'] as String),
      steps: json['steps'] as int,
      activeMinutes: json['activeMinutes'] as int,
    );
  }
}
