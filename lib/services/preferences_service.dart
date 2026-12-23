import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService {
  static const _goalKey = 'daily_step_goal';
  static const _achievementPrefix = 'achievement_';

  Future<int> getDailyGoal(int fallback) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_goalKey) ?? fallback;
  }

  Future<void> setDailyGoal(int goal) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_goalKey, goal);
  }

  Future<List<int>> getWaterEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final values = prefs.getStringList(_waterKey(DateTime.now())) ?? [];
    return values.map(int.parse).toList();
  }

  Future<Map<DateTime, int>> getWaterLogCounts() async {
    final prefs = await SharedPreferences.getInstance();
    final result = <DateTime, int>{};
    for (final key in prefs.getKeys()) {
      if (!key.startsWith('water_')) continue;
      final date = DateTime.tryParse(key.substring(6));
      if (date == null) continue;
      result[DateTime(date.year, date.month, date.day)] =
          (prefs.getStringList(key) ?? []).length;
    }
    return result;
  }

  Future<void> addWater(int amount) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _waterKey(DateTime.now());
    final values = prefs.getStringList(key) ?? [];
    values.add(amount.toString());
    await prefs.setStringList(key, values);
  }

  Future<void> removeLastWater() async {
    final prefs = await SharedPreferences.getInstance();
    final key = _waterKey(DateTime.now());
    final values = prefs.getStringList(key) ?? [];
    if (values.isEmpty) return;
    values.removeLast();
    await prefs.setStringList(key, values);
  }

  Future<void> resetTodayWater() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_waterKey(DateTime.now()), []);
  }

  Future<void> saveAchievement(int steps, int goal) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_achievementPrefix${_dateKey(DateTime.now())}',
      '$steps|$goal',
    );
  }

  String _waterKey(DateTime date) => 'water_${_dateKey(date)}';

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
