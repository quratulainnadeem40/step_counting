import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:step_counting/models/activity_record.dart';

class ActivityRepository {
  static final StreamController<ActivityRecord> _updates =
      StreamController<ActivityRecord>.broadcast();

  static Stream<ActivityRecord> get updates => _updates.stream;

  static const _recordKey = 'activity_records_v1';

  Future<List<ActivityRecord>> getRecords() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_recordKey) ?? [];
    final records = <ActivityRecord>[];
    for (final item in raw) {
      try {
        final json = jsonDecode(item) as Map<String, Object?>;
        records.add(ActivityRecord.fromJson(json));
      } on FormatException {
        continue;
      } on TypeError {
        continue;
      }
    }
    records.sort((a, b) => b.date.compareTo(a.date));
    return records;
  }

  Future<void> saveRecord(ActivityRecord record) async {
    final prefs = await SharedPreferences.getInstance();
    final records = await getRecords();
    final key = ActivityRecord.dateKey(record.date);
    records.removeWhere((item) => ActivityRecord.dateKey(item.date) == key);
    records.add(record);
    records.sort((a, b) => b.date.compareTo(a.date));
    await prefs.setStringList(
      _recordKey,
      records.map((item) => jsonEncode(item.toJson())).toList(),
    );
    _updates.add(record);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_recordKey);
  }

  Future<void> updateGoalForDate(DateTime date, int goal) async {
    final key = ActivityRecord.dateKey(date);
    final records = await getRecords();
    final index = records.indexWhere(
      (record) => ActivityRecord.dateKey(record.date) == key,
    );
    if (index < 0) return;
    records[index] = records[index].copyWith(goal: goal);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _recordKey,
      records.map((item) => jsonEncode(item.toJson())).toList(),
    );
  }
}
