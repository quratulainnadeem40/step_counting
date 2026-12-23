class ActivityCalculations {
  const ActivityCalculations._();

  static double distanceKm({
    required int steps,
    required double heightCm,
  }) {
    final strideLengthMeters = heightCm * 0.415 / 100;
    return steps * strideLengthMeters / 1000;
  }

  static int activeMinutesForSteps(int steps) =>
      (steps / 100).round();

  static int estimatedCalories({
    required int steps,
    required double weightKg,
    int? activeMinutes,
  }) {
    final minutes = activeMinutes ?? activeMinutesForSteps(steps);
    return (weightKg * 3.5 * minutes / 60).round();
  }

  static double goalProgress(List<({int steps, int goal})> records) {
    final totalGoal = records.fold<int>(0, (sum, record) => sum + record.goal);
    if (totalGoal <= 0) return 0;
    final totalSteps = records.fold<int>(
      0,
      (sum, record) => sum + record.steps,
    );
    return (totalSteps / totalGoal).clamp(0.0, 1.0);
  }
}
