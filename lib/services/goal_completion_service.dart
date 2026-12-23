import 'package:step_counting/models/achievement_model.dart';
import 'package:step_counting/services/achievement_repository.dart';

class GoalCompletionService {
  GoalCompletionService({
    AchievementRepository? repository,
    DateTime Function()? clock,
  }) : _repository = repository ?? AchievementRepository(),
       _clock = clock ?? DateTime.now;

  final AchievementRepository _repository;
  final DateTime Function() _clock;

  Future<GoalCompletionModel?> recordIfReached({
    required GoalCompletionKind kind,
    required int goal,
    required int progress,
  }) async {
    if (goal <= 0 || progress < goal) return null;
    final completedAt = _clock();
    final completion = GoalCompletionModel(
      kind: kind,
      date: DateTime(completedAt.year, completedAt.month, completedAt.day),
      goal: goal,
      progress: progress,
      completedAt: completedAt,
    );
    final saved = await _repository.saveGoalCompletion(completion);
    return saved ? completion : null;
  }
}
