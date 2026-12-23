import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:step_counting/models/achievement_model.dart';
import 'package:step_counting/services/achievement_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('step and water completions persist independently', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = AchievementRepository();
    final date = DateTime(2026, 12, 24);

    expect(
      await repository.saveGoalCompletion(
        GoalCompletionModel(
          kind: GoalCompletionKind.steps,
          date: date,
          goal: 8000,
          progress: 8000,
          completedAt: date,
        ),
      ),
      isTrue,
    );
    expect(
      await repository.saveGoalCompletion(
        GoalCompletionModel(
          kind: GoalCompletionKind.water,
          date: date,
          goal: 2000,
          progress: 2050,
          completedAt: date,
        ),
      ),
      isTrue,
    );

    final completions = await repository.getGoalCompletions();
    expect(completions, hasLength(2));
    expect(
      completions.map((item) => item.kind),
      containsAll([GoalCompletionKind.steps, GoalCompletionKind.water]),
    );
  });

  test('same goal and date completion is not saved twice', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = AchievementRepository();
    final date = DateTime(2026, 12, 24);
    final completion = GoalCompletionModel(
      kind: GoalCompletionKind.steps,
      date: date,
      goal: 8000,
      progress: 8100,
      completedAt: date,
    );

    expect(await repository.saveGoalCompletion(completion), isTrue);
    expect(await repository.saveGoalCompletion(completion), isFalse);
    expect(await repository.getGoalCompletions(), hasLength(1));
  });

  test('changing a goal creates a distinct completion event', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = AchievementRepository();
    final date = DateTime(2026, 12, 24);

    await repository.saveGoalCompletion(
      GoalCompletionModel(
        kind: GoalCompletionKind.steps,
        date: date,
        goal: 8000,
        progress: 8000,
        completedAt: date,
      ),
    );
    await repository.saveGoalCompletion(
      GoalCompletionModel(
        kind: GoalCompletionKind.steps,
        date: date,
        goal: 10000,
        progress: 10000,
        completedAt: date,
      ),
    );

    expect(await repository.getGoalCompletions(), hasLength(2));
  });
}
