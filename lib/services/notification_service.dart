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
    return status.isGranted;
  }

  Future<void> apply(SettingsSnapshot settings) async {
    await initialize();
    final permitted = await Permission.notification.isGranted;
    if (!permitted) {
      await cancelAll();
      return;
    }

    await _plugin.cancelAll();
    if (settings.dailyReminder) {
      await _scheduleDaily(
        id: 1,
        time: settings.dailyReminderTime,
        title: 'Time for a walk',
        body: 'A few steps now can make your day healthier.',
      );
    }
    if (settings.dailySummary) {
      await _scheduleDaily(
        id: 3,
        time: settings.summaryTime,
        title: 'Your daily activity summary',
        body: 'Review today\'s steps, distance and goal progress.',
      );
    }
    if (settings.motivationReminder) {
      await _scheduleDaily(
        id: 4,
        time: settings.motivationTime,
        title: 'Keep moving',
        body: 'Every step makes a difference. Keep growing!',
      );
    }
    if (settings.waterReminder) {
      await _scheduleWaterReminders(settings);
    }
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
      await _scheduleDaily(
        id: id++,
        time: TimeOfDay(hour: hour, minute: settings.waterReminderTime.minute),
        title: 'Water reminder',
        body: 'Take a short break and drink some water.',
      );
      hour += (interval / 60).ceil();
    }
  }

  Future<void> _scheduleDaily({
    required int id,
    required TimeOfDay time,
    required String title,
    required String body,
  }) async {
    var scheduled = tz.TZDateTime(
      tz.local,
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
      time.hour,
      time.minute,
    );
    if (scheduled.isBefore(tz.TZDateTime.now(tz.local))) {
      scheduled = scheduled.add(const Duration(days: 1));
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
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: title,
      body: body,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }
}
