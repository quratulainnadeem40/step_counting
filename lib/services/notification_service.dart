import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:step_counting/services/settings_store.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static final instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    final timezone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timezone.identifier));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    await initialize();
    final status = await Permission.notification.request();
    if (!status.isGranted) return false;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final exactAllowed = await android?.canScheduleExactNotifications();
    if (exactAllowed == false) {
      await android?.requestExactAlarmsPermission();
    }
    final exactAllowedNow = await android?.canScheduleExactNotifications();
    return exactAllowedNow ?? true;
  }

  Future<bool> apply(SettingsSnapshot settings) async {
    await initialize();
    final permitted = await Permission.notification.isGranted;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final exactAllowed = await android?.canScheduleExactNotifications();
    if (!permitted || exactAllowed == false) {
      await cancelAll();
      return false;
    }

    await _plugin.cancelAll();
    if (settings.dailyReminder) {
      await _scheduleForDays(
        baseId: 100,
        days: _reminderDays(settings),
        time: settings.dailyReminderTime,
        title: 'Time for a walk',
        body: 'A few steps now can make your day healthier.',
      );
    }
    if (settings.dailySummary) {
      await _scheduleForDays(
        baseId: 200,
        days: _reminderDays(settings),
        time: settings.summaryTime,
        title: 'Your daily activity summary',
        body: 'Review today\'s steps, distance and goal progress.',
      );
    }
    if (settings.motivationReminder) {
      await _scheduleForDays(
        baseId: 300,
        days: _reminderDays(settings),
        time: settings.motivationTime,
        title: 'Keep moving',
        body: 'Every step makes a difference. Keep growing!',
      );
    }
    if (settings.waterReminder) {
      await _scheduleWaterReminders(settings);
    }
    return true;
  }

  Future<void> cancelAll() async {
    await initialize();
    await _plugin.cancelAll();
  }

  Future<void> showGoalCompleted(int steps) async {
    await initialize();
    final settings = SettingsStore.instance.value;
    final permitted = await Permission.notification.isGranted;
    if (!settings.goalNotification || !permitted) return;
    await _plugin.show(
      id: 2,
      title: 'Daily Goal Completed!',
      body: 'You reached your goal with $steps steps today.',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'steptrack_goals',
          'StepTrack goal completion',
          channelDescription: 'Daily goal completion notifications',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
    );
  }

  Future<void> _scheduleWaterReminders(SettingsSnapshot settings) async {
    final interval = settings.waterReminderInterval;
    var hour = settings.waterReminderTime.hour;
    var id = 10;
    while (hour < 22 && id < 30) {
      await _scheduleForDays(
        baseId: id,
        days: _reminderDays(settings),
        time: TimeOfDay(hour: hour, minute: settings.waterReminderTime.minute),
        title: 'Water reminder',
        body: 'Take a short break and drink some water.',
      );
      id += 10;
      hour += (interval / 60).ceil();
    }
  }

  Future<void> _scheduleDaily({
    required int id,
    required TimeOfDay time,
    required String title,
    required String body,
    int? weekday,
  }) async {
    var scheduled = tz.TZDateTime(
      tz.local,
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
      time.hour,
      time.minute,
    );
    if (weekday != null) {
      while (scheduled.weekday != weekday) {
        scheduled = scheduled.add(const Duration(days: 1));
      }
    }
    if (scheduled.isBefore(tz.TZDateTime.now(tz.local))) {
      scheduled = scheduled.add(Duration(days: weekday == null ? 1 : 7));
    }
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: scheduled,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'steptrack_reminders',
          'StepTrack reminders',
          channelDescription: 'Walking, goal and water reminders',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      title: title,
      body: body,
      matchDateTimeComponents: weekday == null
          ? DateTimeComponents.time
          : DateTimeComponents.dayOfWeekAndTime,
    );
  }

  Future<void> _scheduleForDays({
    required int baseId,
    required List<int> days,
    required TimeOfDay time,
    required String title,
    required String body,
  }) async {
    if (days.length == 7) {
      await _scheduleDaily(id: baseId, time: time, title: title, body: body);
      return;
    }
    for (final day in days) {
      await _scheduleDaily(
        id: baseId + day,
        weekday: day,
        time: time,
        title: title,
        body: body,
      );
    }
  }

  List<int> _reminderDays(SettingsSnapshot settings) {
    if (settings.customReminderSchedule == 'Every day') {
      return [1, 2, 3, 4, 5, 6, 7];
    }
    if (settings.customReminderSchedule == 'Weekdays') {
      return [1, 2, 3, 4, 5];
    }
    return settings.reminderDays;
  }
}
