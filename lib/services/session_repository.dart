import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:step_counting/models/walking_session.dart';

class SessionRepository {
  static const _key = 'walking_sessions_v1';

  Future<List<WalkingSession>> getSessions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    final sessions = <WalkingSession>[];
    for (final item in raw) {
      try {
        sessions.add(
          WalkingSession.fromJson(jsonDecode(item) as Map<String, Object?>),
        );
      } on FormatException {
        continue;
      } on TypeError {
        continue;
      }
    }
    sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return sessions;
  }

  Future<void> saveSession(WalkingSession session) async {
    final prefs = await SharedPreferences.getInstance();
    final sessions = await getSessions();
    sessions.add(session);
    sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    await prefs.setStringList(
      _key,
      sessions.map((item) => jsonEncode(item.toJson())).toList(),
    );
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
