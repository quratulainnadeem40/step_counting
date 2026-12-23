import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:step_counting/models/streak_model.dart';

class StreakRepository {
  static const _key = 'streak_model_v1';

  Future<StreakModel?> getModel() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) return null;
    return StreakModel.fromJson(decoded);
  }

  Future<void> saveModel(StreakModel model) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(model.toJson()));
  }
}
