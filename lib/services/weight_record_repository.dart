import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:step_counting/models/weight_record.dart';

class WeightRecordRepository {
  static const _key = 'weight_records_v1';

  Future<List<WeightRecord>> getRecords() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    final records = <WeightRecord>[];
    for (final item in raw) {
      try {
        records.add(
          WeightRecord.fromJson(jsonDecode(item) as Map<String, Object?>),
        );
      } on FormatException {
        continue;
      } on TypeError {
        continue;
      }
    }
    records.sort((a, b) => a.date.compareTo(b.date));
    return records;
  }

  Future<void> saveRecord(WeightRecord record) async {
    final prefs = await SharedPreferences.getInstance();
    final records = await getRecords();
    records.add(record);
    await prefs.setStringList(
      _key,
      records.map((item) => jsonEncode(item.toJson())).toList(),
    );
  }
}
