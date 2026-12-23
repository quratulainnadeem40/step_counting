import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:step_counting/models/achievement_model.dart';
import 'package:step_counting/services/achievement_repository.dart';
import 'package:step_counting/services/goal_completion_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('does not record an incomplete goal', () async {
    SharedPreferences.setMockInitialValues({});
    final service = GoalCompletionService(
      repository: AchievementRepository(),
      clock: () => DateTime(2026, 12, 24, 12),
    );

    final result = await service.recordIfReached(
      kind: GoalCompletionKind.steps,
      goal: 8000,
      progress: 7999,
    );

    expect(result, isNull);
    expect(await AchievementRepository().getGoalCompletions(), isEmpty);
  });

  test(
    'records separate step and water completions once per goal and day',
    () async {
      SharedPreferences.setMockInitialValues({});
      final repository = AchievementRepository();
      final service = GoalCompletionService(
        repository: repository,
        clock: () => DateTime(2026, 12, 24, 12),
      );

      final steps = await service.recordIfReached(
        kind: GoalCompletionKind.steps,
        goal: 8000,
        progress: 8200,
      );
      final repeatedSteps = await service.recordIfReached(
        kind: GoalCompletionKind.steps,
        goal: 8000,
        progress: 8300,
      );
      final water = await service.recordIfReached(
        kind: GoalCompletionKind.water,
        goal: 2000,
        progress: 2050,
      );

      expect(steps?.progress, 8200);
      expect(repeatedSteps, isNull);
      expect(water?.progress, 2050);
      expect(await repository.getGoalCompletions(), hasLength(2));
    },
  );

  test('changed goal can be completed independently', () async {
    SharedPreferences.setMockInitialValues({});
    final service = GoalCompletionService(
      repository: AchievementRepository(),
      clock: () => DateTime(2026, 12, 24),
    );

    await service.recordIfReached(
      kind: GoalCompletionKind.steps,
      goal: 8000,
      progress: 8000,
    );
    final nextGoal = await service.recordIfReached(
      kind: GoalCompletionKind.steps,
      goal: 10000,
      progress: 10000,
    );

    expect(nextGoal?.goal, 10000);
    expect(await AchievementRepository().getGoalCompletions(), hasLength(2));
  });
}
