import 'package:flutter_test/flutter_test.dart';
import 'package:step_counting/services/activity_calculations.dart';

void main() {
  test('distance uses height-based stride length', () {
    expect(
      ActivityCalculations.distanceKm(steps: 1000, heightCm: 170),
      closeTo(0.7055, 0.000001),
    );
  });

  test('calorie estimate uses weight and active duration', () {
    expect(
      ActivityCalculations.estimatedCalories(
        steps: 100,
        weightKg: 70,
        activeMinutes: 1,
      ),
      4,
    );
  });

  test('goal progress sums individual daily goals', () {
    expect(
      ActivityCalculations.goalProgress([
        (steps: 8000, goal: 8000),
        (steps: 4000, goal: 10000),
      ]),
      2 / 3,
    );
  });
}
