import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:step_counting/models/achievement_model.dart';

class AchievementRepository {
  static const _key = 'achievement_unlocks_v1';
  static const _goalCompletionsKey = 'goal_completion_events_v1';

  Future<Map<String, DateTime>> getUnlocks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return {};
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return {};
    return decoded.map((key, value) {
      return MapEntry(key.toString(), DateTime.parse(value.toString()));
    });
  }

  Future<void> saveUnlocks(Map<String, DateTime> unlocks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(
        unlocks.map((key, value) => MapEntry(key, value.toIso8601String())),
      ),
    );
  }

  Future<List<GoalCompletionModel>> getGoalCompletions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_goalCompletionsKey);
    if (raw == null) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];
    return decoded
        .whereType<Map<String, Object?>>()
        .map(GoalCompletionModel.fromJson)
        .toList();
  }

  Future<bool> saveGoalCompletion(GoalCompletionModel completion) async {
    final prefs = await SharedPreferences.getInstance();
    final completions = await getGoalCompletions();
    if (completions.any((item) => item.id == completion.id)) return false;
    completions.add(completion);
    await prefs.setString(
      _goalCompletionsKey,
      jsonEncode(completions.map((item) => item.toJson()).toList()),
    );
    return true;
  }
}
