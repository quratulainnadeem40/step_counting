import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:step_counting/services/activity_repository.dart';
import 'package:step_counting/models/weight_record.dart';
import 'package:step_counting/services/weight_record_repository.dart';

enum DistanceUnit { kilometers, miles }

enum WeightUnit { kilograms, pounds }

enum HeightUnit { centimeters, feetInches }

enum WaterUnit { milliliters, fluidOunces }

class SettingsSnapshot {
  const SettingsSnapshot({
    required this.firstName,
    required this.lastName,
    required this.gender,
    required this.birthday,
    required this.heightCm,
    required this.weightKg,
    required this.fitnessGoal,
    required this.profilePicturePath,
    required this.dailyGoal,
    required this.distanceUnit,
    required this.weightUnit,
    required this.heightUnit,
    required this.waterUnit,
    required this.waterGoal,
    required this.waterReminderInterval,
    required this.dailyReminder,
    required this.goalNotification,
    required this.dailySummary,
    required this.waterReminder,
    required this.motivationReminder,
    required this.dailyReminderTime,
    required this.summaryTime,
    required this.waterReminderTime,
    required this.motivationTime,
    required this.themeMode,
    required this.localeCode,
    required this.tutorialCompleted,
    required this.soundEnabled,
    required this.hapticEnabled,
    required this.customReminderSchedule,
    required this.reminderDays,
    required this.inactivityReminder,
    required this.inactivityInterval,
    required this.privacyLocalOnly,
    required this.appLockEnabled,
    required this.widgetMetric,
    required this.widgetSize,
    required this.accessibilityTextScale,
    required this.highContrast,
    required this.reduceMotion,
  });

  final String firstName;
  final String lastName;
  String get fullName {
    final first = firstName.trim();
    final last = lastName.trim();
    if (first.isEmpty) return last;
    if (last.isEmpty) return first;
    return '$first $last';
  }

  final String gender;
  final DateTime birthday;
  final double heightCm;
  final double weightKg;
  final String fitnessGoal;
  final String profilePicturePath;
  final int dailyGoal;
  final DistanceUnit distanceUnit;
  final WeightUnit weightUnit;
  final HeightUnit heightUnit;
  final WaterUnit waterUnit;
  final int waterGoal;
  final int waterReminderInterval;
  final bool dailyReminder;
  final bool goalNotification;
  final bool dailySummary;
  final bool waterReminder;
  final bool motivationReminder;
  final TimeOfDay dailyReminderTime;
  final TimeOfDay summaryTime;
  final TimeOfDay waterReminderTime;
  final TimeOfDay motivationTime;
  final ThemeMode themeMode;
  final String localeCode;
  final bool tutorialCompleted;
  final bool soundEnabled;
  final bool hapticEnabled;
  final String customReminderSchedule;
  final List<int> reminderDays;
  final bool inactivityReminder;
  final int inactivityInterval;
  final bool privacyLocalOnly;
  final bool appLockEnabled;
  final String widgetMetric;
  final String widgetSize;
  final double accessibilityTextScale;
  final bool highContrast;
  final bool reduceMotion;

  factory SettingsSnapshot.defaults() => SettingsSnapshot(
    firstName: 'Friend',
    lastName: '',
    gender: '',
    birthday: DateTime(DateTime.now().year - 30, 6, 15),
    heightCm: 170,
    weightKg: 70,
    fitnessGoal: '',
    profilePicturePath: '',
    dailyGoal: 8000,
    distanceUnit: DistanceUnit.kilometers,
    weightUnit: WeightUnit.kilograms,
    heightUnit: HeightUnit.centimeters,
    waterUnit: WaterUnit.milliliters,
    waterGoal: 2000,
    waterReminderInterval: 120,
    dailyReminder: false,
    goalNotification: true,
    dailySummary: false,
    waterReminder: false,
    motivationReminder: false,
    dailyReminderTime: const TimeOfDay(hour: 8, minute: 0),
    summaryTime: const TimeOfDay(hour: 20, minute: 0),
    waterReminderTime: const TimeOfDay(hour: 10, minute: 0),
    motivationTime: const TimeOfDay(hour: 16, minute: 0),
    themeMode: ThemeMode.system,
    localeCode: 'ur',
    tutorialCompleted: false,
    soundEnabled: true,
    hapticEnabled: true,
    customReminderSchedule: 'Every day',
    reminderDays: const [1, 2, 3, 4, 5, 6, 7],
    inactivityReminder: false,
    inactivityInterval: 60,
    privacyLocalOnly: true,
    appLockEnabled: false,
    widgetMetric: 'Steps',
    widgetSize: 'Small',
    accessibilityTextScale: 1,
    highContrast: false,
    reduceMotion: false,
  );

  SettingsSnapshot copyWith({
    String? firstName,
    String? lastName,
    String? gender,
    DateTime? birthday,
    double? heightCm,
    double? weightKg,
    String? fitnessGoal,
    String? profilePicturePath,
    int? dailyGoal,
    DistanceUnit? distanceUnit,
    WeightUnit? weightUnit,
    HeightUnit? heightUnit,
    WaterUnit? waterUnit,
    int? waterGoal,
    int? waterReminderInterval,
    bool? dailyReminder,
    bool? goalNotification,
    bool? dailySummary,
    bool? waterReminder,
    bool? motivationReminder,
    TimeOfDay? dailyReminderTime,
    TimeOfDay? summaryTime,
    TimeOfDay? waterReminderTime,
    TimeOfDay? motivationTime,
    ThemeMode? themeMode,
    String? localeCode,
    bool? tutorialCompleted,
    bool? soundEnabled,
    bool? hapticEnabled,
    String? customReminderSchedule,
    List<int>? reminderDays,
    bool? inactivityReminder,
    int? inactivityInterval,
    bool? privacyLocalOnly,
    bool? appLockEnabled,
    String? widgetMetric,
    String? widgetSize,
    double? accessibilityTextScale,
    bool? highContrast,
    bool? reduceMotion,
  }) {
    return SettingsSnapshot(
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      gender: gender ?? this.gender,
      birthday: birthday ?? this.birthday,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      fitnessGoal: fitnessGoal ?? this.fitnessGoal,
      profilePicturePath: profilePicturePath ?? this.profilePicturePath,
      dailyGoal: dailyGoal ?? this.dailyGoal,
      distanceUnit: distanceUnit ?? this.distanceUnit,
      weightUnit: weightUnit ?? this.weightUnit,
      heightUnit: heightUnit ?? this.heightUnit,
      waterUnit: waterUnit ?? this.waterUnit,
      waterGoal: waterGoal ?? this.waterGoal,
      waterReminderInterval:
          waterReminderInterval ?? this.waterReminderInterval,
      dailyReminder: dailyReminder ?? this.dailyReminder,
      goalNotification: goalNotification ?? this.goalNotification,
      dailySummary: dailySummary ?? this.dailySummary,
      waterReminder: waterReminder ?? this.waterReminder,
      motivationReminder: motivationReminder ?? this.motivationReminder,
      dailyReminderTime: dailyReminderTime ?? this.dailyReminderTime,
      summaryTime: summaryTime ?? this.summaryTime,
      waterReminderTime: waterReminderTime ?? this.waterReminderTime,
      motivationTime: motivationTime ?? this.motivationTime,
      themeMode: themeMode ?? this.themeMode,
      localeCode: localeCode ?? this.localeCode,
      tutorialCompleted: tutorialCompleted ?? this.tutorialCompleted,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      hapticEnabled: hapticEnabled ?? this.hapticEnabled,
      customReminderSchedule:
          customReminderSchedule ?? this.customReminderSchedule,
      reminderDays: reminderDays ?? this.reminderDays,
      inactivityReminder: inactivityReminder ?? this.inactivityReminder,
      inactivityInterval: inactivityInterval ?? this.inactivityInterval,
      privacyLocalOnly: privacyLocalOnly ?? this.privacyLocalOnly,
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      widgetMetric: widgetMetric ?? this.widgetMetric,
      widgetSize: widgetSize ?? this.widgetSize,
      accessibilityTextScale:
          accessibilityTextScale ?? this.accessibilityTextScale,
      highContrast: highContrast ?? this.highContrast,
      reduceMotion: reduceMotion ?? this.reduceMotion,
    );
  }

  int get age {
    final now = DateTime.now();
    var result = now.year - birthday.year;
    if (now.month < birthday.month ||
        (now.month == birthday.month && now.day < birthday.day)) {
      result--;
    }
    return result;
  }
}

class SettingsStore {
  SettingsStore._();

  static final instance = SettingsStore._();

  final notifier = ValueNotifier<SettingsSnapshot>(SettingsSnapshot.defaults());
  bool _loaded = false;
  bool _profileInitialized = false;
  bool _profileComplete = false;
  bool _onboardingCompleted = false;
  int _profileSchemaVersion = 0;

  SettingsSnapshot get value => notifier.value;
  bool get hasCompleteProfile => _profileComplete;
  bool get onboardingCompleted =>
      _profileComplete &&
      (_onboardingCompleted ||
          (_profileInitialized && _profileSchemaVersion == 0));

  Future<void> load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    notifier.value = _read(prefs);
    _readStartupState(prefs);
    _loaded = true;
  }

  Future<void> reload() async {
    final prefs = await SharedPreferences.getInstance();
    notifier.value = _read(prefs);
    _readStartupState(prefs);
    _loaded = true;
  }

  Future<void> initializeOnboarding({
    required String firstName,
    String lastName = '',
    required String gender,
    required double heightCm,
    required int goal,
    DateTime? birthday,
    double? weightKg,
  }) async {
    await load();
    final prefs = await SharedPreferences.getInstance();
    final updated = value.copyWith(
      firstName: firstName,
      lastName: lastName,
      gender: gender,
      heightCm: heightCm,
      dailyGoal: goal,
      birthday: birthday,
      weightKg: weightKg,
    );
    await update(updated);
    await prefs.setBool('profile_initialized', true);
    _profileInitialized = true;
    _profileComplete = _hasCompleteProfile(prefs);
  }

  Future<void> completeOnboarding({
    required String firstName,
    String lastName = '',
    required String gender,
    required double heightCm,
    required double weightKg,
    required DateTime birthday,
    required String fitnessGoal,
    required int goal,
    required HeightUnit heightUnit,
    required WeightUnit weightUnit,
    required bool activityPermissionGranted,
    required bool notificationPermissionGranted,
  }) async {
    await load();
    final updated = value.copyWith(
      firstName: firstName,
      lastName: lastName,
      gender: gender,
      heightCm: heightCm,
      weightKg: weightKg,
      birthday: birthday,
      fitnessGoal: fitnessGoal,
      dailyGoal: goal,
      heightUnit: heightUnit,
      weightUnit: weightUnit,
    );
    await update(updated);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('profile_schema_version', 1);
    await prefs.setBool('profile_initialized', true);
    await prefs.setBool(
      'permission_activity_recognition',
      activityPermissionGranted,
    );
    await prefs.setBool(
      'permission_notifications',
      notificationPermissionGranted,
    );
    await prefs.setBool('onboarding_completed', true);

    _profileSchemaVersion = 1;
    _profileInitialized = true;
    _profileComplete = _hasCompleteProfile(prefs);
    _onboardingCompleted = true;
  }

  Future<void> update(SettingsSnapshot snapshot) async {
    final previousGoal = value.dailyGoal;
    final previousWeight = value.weightKg;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile_first_name', snapshot.firstName);
    await prefs.setString('profile_last_name', snapshot.lastName);
    await prefs.setString('profile_gender', snapshot.gender);
    await prefs.setString(
      'profile_birthday',
      snapshot.birthday.toIso8601String(),
    );
    await prefs.setDouble('profile_height_cm', snapshot.heightCm);
    await prefs.setDouble('profile_weight_kg', snapshot.weightKg);
    await prefs.setString('fitness_goal', snapshot.fitnessGoal);
    await prefs.setString('profile_picture_path', snapshot.profilePicturePath);
    await prefs.setInt('daily_step_goal', snapshot.dailyGoal);
    await prefs.setString('distance_unit', snapshot.distanceUnit.name);
    await prefs.setString('weight_unit', snapshot.weightUnit.name);
    await prefs.setString('height_unit', snapshot.heightUnit.name);
    await prefs.setString('water_unit', snapshot.waterUnit.name);
    await prefs.setInt('daily_water_goal', snapshot.waterGoal);
    await prefs.setInt(
      'water_reminder_interval',
      snapshot.waterReminderInterval,
    );
    await prefs.setBool('notification_daily_reminder', snapshot.dailyReminder);
    await prefs.setBool(
      'notification_goal_completion',
      snapshot.goalNotification,
    );
    await prefs.setBool('notification_daily_summary', snapshot.dailySummary);
    await prefs.setBool('notification_water_reminder', snapshot.waterReminder);
    await prefs.setBool('notification_motivation', snapshot.motivationReminder);
    await prefs.setString(
      'notification_daily_time',
      _timeKey(snapshot.dailyReminderTime),
    );
    await prefs.setString(
      'notification_summary_time',
      _timeKey(snapshot.summaryTime),
    );
    await prefs.setString(
      'notification_water_time',
      _timeKey(snapshot.waterReminderTime),
    );
    await prefs.setString(
      'notification_motivation_time',
      _timeKey(snapshot.motivationTime),
    );
    await prefs.setString('theme_mode', snapshot.themeMode.name);
    await prefs.setString('locale_code', snapshot.localeCode);
    await prefs.setBool('tutorial_completed', snapshot.tutorialCompleted);
    await prefs.setBool('sound_enabled', snapshot.soundEnabled);
    await prefs.setBool('haptic_enabled', snapshot.hapticEnabled);
    await prefs.setString(
      'custom_reminder_schedule',
      snapshot.customReminderSchedule,
    );
    await prefs.setStringList(
      'reminder_days',
      snapshot.reminderDays.map((day) => day.toString()).toList(),
    );
    await prefs.setBool('inactivity_reminder', snapshot.inactivityReminder);
    await prefs.setInt('inactivity_interval', snapshot.inactivityInterval);
    await prefs.setBool('privacy_local_only', snapshot.privacyLocalOnly);
    await prefs.setBool('app_lock_enabled', snapshot.appLockEnabled);
    await prefs.setString('widget_metric', snapshot.widgetMetric);
    await prefs.setString('widget_size', snapshot.widgetSize);
    await prefs.setDouble(
      'accessibility_text_scale',
      snapshot.accessibilityTextScale,
    );
    await prefs.setBool('high_contrast', snapshot.highContrast);
    await prefs.setBool('reduce_motion', snapshot.reduceMotion);
    notifier.value = snapshot;
    if (previousWeight != snapshot.weightKg) {
      try {
        await WeightRecordRepository().saveRecord(
          WeightRecord(date: DateTime.now(), weightKg: snapshot.weightKg),
        );
      } catch (error, stackTrace) {
        debugPrint(
          'StepTrack could not save the weight record: $error\n$stackTrace',
        );
      }
    }
    if (previousGoal != snapshot.dailyGoal) {
      try {
        await ActivityRepository().updateGoalForDate(
          DateTime.now(),
          snapshot.dailyGoal,
        );
      } catch (error, stackTrace) {
        debugPrint(
          'StepTrack could not update the activity goal: $error\n$stackTrace',
        );
      }
    }
  }

  Future<void> completeTutorial() async {
    await update(value.copyWith(tutorialCompleted: true));
  }

  Future<String> backupJson() async {
    final prefs = await SharedPreferences.getInstance();
    final data = <String, Object?>{};
    for (final key in prefs.getKeys()) {
      data[key] = prefs.get(key);
    }
    return jsonEncode({'version': 1, 'data': data});
  }

  Future<void> restoreJson(String json) async {
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, Object?> ||
        decoded['version'] != 1 ||
        decoded['data'] is! Map) {
      throw const FormatException('Invalid StepTrack backup file.');
    }
    final data = decoded['data'] as Map;
    _validateBackupData(data);
    final prefs = await SharedPreferences.getInstance();
    final previous = _snapshotValues(prefs);
    try {
      await prefs.clear();
      for (final entry in data.entries) {
        final key = entry.key.toString();
        final value = entry.value;
        if (value is String) {
          await prefs.setString(key, value);
        } else if (value is bool) {
          await prefs.setBool(key, value);
        } else if (value is int) {
          await prefs.setInt(key, value);
        } else if (value is double) {
          await prefs.setDouble(key, value);
        } else if (value is List) {
          await prefs.setStringList(key, value.cast<String>());
        } else {
          throw const FormatException('Backup contains unsupported data.');
        }
      }
    } catch (_) {
      await prefs.clear();
      await _restoreValues(prefs, previous);
      rethrow;
    }
    await reload();
  }

  Future<void> resetApplicationData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    notifier.value = SettingsSnapshot.defaults();
    _profileInitialized = false;
    _profileComplete = false;
    _onboardingCompleted = false;
    _profileSchemaVersion = 0;
    _loaded = true;
  }

  SettingsSnapshot _read(SharedPreferences prefs) {
    final birthday = DateTime.tryParse(
      prefs.getString('profile_birthday') ?? '',
    );
    return SettingsSnapshot(
      firstName: prefs.getString('profile_first_name') ?? 'Friend',
      lastName: prefs.getString('profile_last_name') ?? '',
      gender: prefs.getString('profile_gender') ?? '',
      birthday: birthday ?? DateTime(DateTime.now().year - 30, 6, 15),
      heightCm: prefs.getDouble('profile_height_cm') ?? 170,
      weightKg: prefs.getDouble('profile_weight_kg') ?? 70,
      fitnessGoal: prefs.getString('fitness_goal') ?? '',
      profilePicturePath: prefs.getString('profile_picture_path') ?? '',
      dailyGoal: prefs.getInt('daily_step_goal') ?? 8000,
      distanceUnit: _distanceUnit(prefs.getString('distance_unit')),
      weightUnit: _weightUnit(prefs.getString('weight_unit')),
      heightUnit: _heightUnit(prefs.getString('height_unit')),
      waterUnit: _waterUnit(prefs.getString('water_unit')),
      waterGoal: prefs.getInt('daily_water_goal') ?? 2000,
      waterReminderInterval: prefs.getInt('water_reminder_interval') ?? 120,
      dailyReminder: prefs.getBool('notification_daily_reminder') ?? false,
      goalNotification: prefs.getBool('notification_goal_completion') ?? true,
      dailySummary: prefs.getBool('notification_daily_summary') ?? false,
      waterReminder: prefs.getBool('notification_water_reminder') ?? false,
      motivationReminder: prefs.getBool('notification_motivation') ?? false,
      dailyReminderTime: _readTime(
        prefs.getString('notification_daily_time'),
        const TimeOfDay(hour: 8, minute: 0),
      ),
      summaryTime: _readTime(
        prefs.getString('notification_summary_time'),
        const TimeOfDay(hour: 20, minute: 0),
      ),
      waterReminderTime: _readTime(
        prefs.getString('notification_water_time'),
        const TimeOfDay(hour: 10, minute: 0),
      ),
      motivationTime: _readTime(
        prefs.getString('notification_motivation_time'),
        const TimeOfDay(hour: 16, minute: 0),
      ),
      themeMode: _themeMode(prefs.getString('theme_mode')),
      localeCode: prefs.getString('locale_code') ?? 'ur',
      tutorialCompleted: prefs.getBool('tutorial_completed') ?? false,
      soundEnabled: prefs.getBool('sound_enabled') ?? true,
      hapticEnabled: prefs.getBool('haptic_enabled') ?? true,
      customReminderSchedule:
          prefs.getString('custom_reminder_schedule') ?? 'Every day',
      reminderDays: _reminderDays(prefs.getStringList('reminder_days')),
      inactivityReminder: prefs.getBool('inactivity_reminder') ?? false,
      inactivityInterval: prefs.getInt('inactivity_interval') ?? 60,
      privacyLocalOnly: prefs.getBool('privacy_local_only') ?? true,
      appLockEnabled: prefs.getBool('app_lock_enabled') ?? false,
      widgetMetric: prefs.getString('widget_metric') ?? 'Steps',
      widgetSize: prefs.getString('widget_size') ?? 'Small',
      accessibilityTextScale: prefs.getDouble('accessibility_text_scale') ?? 1,
      highContrast: prefs.getBool('high_contrast') ?? false,
      reduceMotion: prefs.getBool('reduce_motion') ?? false,
    );
  }

  void _readStartupState(SharedPreferences prefs) {
    _profileInitialized = prefs.getBool('profile_initialized') ?? false;
    _onboardingCompleted = prefs.getBool('onboarding_completed') ?? false;
    _profileSchemaVersion = prefs.getInt('profile_schema_version') ?? 0;
    _profileComplete = _hasCompleteProfile(prefs);
  }

  static bool _hasCompleteProfile(SharedPreferences prefs) {
    final firstName = prefs.getString('profile_first_name');
    final gender = prefs.getString('profile_gender');
    final birthday = DateTime.tryParse(
      prefs.getString('profile_birthday') ?? '',
    );
    final heightCm = prefs.getDouble('profile_height_cm');
    final weightKg = prefs.getDouble('profile_weight_kg');
    final goal = prefs.getInt('daily_step_goal');
    return (prefs.getBool('profile_initialized') ?? false) &&
        firstName != null &&
        firstName.trim().isNotEmpty &&
        gender != null &&
        gender.trim().isNotEmpty &&
        birthday != null &&
        heightCm != null &&
        heightCm > 0 &&
        weightKg != null &&
        weightKg > 0 &&
        goal != null &&
        goal > 0;
  }

  static TimeOfDay _readTime(String? value, TimeOfDay fallback) {
    if (value == null) return fallback;
    final parts = value.split(':');
    if (parts.length != 2) return fallback;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      return fallback;
    }
    return TimeOfDay(hour: hour, minute: minute);
  }

  static DistanceUnit _distanceUnit(String? value) =>
      DistanceUnit.values.where((unit) => unit.name == value).firstOrNull ??
      DistanceUnit.kilometers;

  static WeightUnit _weightUnit(String? value) =>
      WeightUnit.values.where((unit) => unit.name == value).firstOrNull ??
      WeightUnit.kilograms;

  static HeightUnit _heightUnit(String? value) =>
      HeightUnit.values.where((unit) => unit.name == value).firstOrNull ??
      HeightUnit.centimeters;

  static WaterUnit _waterUnit(String? value) =>
      WaterUnit.values.where((unit) => unit.name == value).firstOrNull ??
      WaterUnit.milliliters;

  static ThemeMode _themeMode(String? value) =>
      ThemeMode.values.where((mode) => mode.name == value).firstOrNull ??
      ThemeMode.system;

  static List<int> _reminderDays(List<String>? values) {
    final parsed =
        values
            ?.map(int.tryParse)
            .whereType<int>()
            .where((day) => day >= 1 && day <= 7)
            .toList() ??
        <int>[];
    return parsed.isEmpty ? [1, 2, 3, 4, 5, 6, 7] : parsed;
  }

  static void _validateBackupData(Map data) {
    for (final entry in data.entries) {
      if (entry.key is! String) {
        throw const FormatException('Backup contains an invalid key.');
      }

      final value = entry.value;
      if (value is! String &&
          value is! bool &&
          value is! int &&
          value is! double &&
          value is! List) {
        throw const FormatException('Backup contains unsupported data.');
      }
      if (value is List && value.any((item) => item is! String)) {
        throw const FormatException('Backup contains invalid list data.');
      }
    }
  }

  static Map<String, Object?> _snapshotValues(SharedPreferences prefs) {
    final values = <String, Object?>{};
    for (final key in prefs.getKeys()) {
      values[key] = prefs.get(key);
    }
    return values;
  }

  static Future<void> _restoreValues(
    SharedPreferences prefs,
    Map<String, Object?> values,
  ) async {
    for (final entry in values.entries) {
      final value = entry.value;
      if (value is String) {
        await prefs.setString(entry.key, value);
      } else if (value is bool) {
        await prefs.setBool(entry.key, value);
      } else if (value is int) {
        await prefs.setInt(entry.key, value);
      } else if (value is double) {
        await prefs.setDouble(entry.key, value);
      } else if (value is List) {
        await prefs.setStringList(entry.key, value.cast<String>());
      }
    }
  }

  static String _timeKey(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';
}
