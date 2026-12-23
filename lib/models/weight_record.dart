class WeightRecord {
  const WeightRecord({required this.date, required this.weightKg});

  final DateTime date;
  final double weightKg;

  Map<String, Object> toJson() => {
    'date': date.toIso8601String(),
    'weightKg': weightKg,
  };

  factory WeightRecord.fromJson(Map<String, Object?> json) {
    return WeightRecord(
      date: DateTime.parse(json['date'] as String),
      weightKg: (json['weightKg'] as num).toDouble(),
    );
  }
}
