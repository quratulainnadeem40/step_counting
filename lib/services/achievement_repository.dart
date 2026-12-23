import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class AchievementRepository {
  static const _key = 'achievement_unlocks_v1';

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
}
