import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:pocketflow/core/utils/logger.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Local, offline notifications: daily expense reminder, monthly budget
/// review and one-off bill reminders. Nothing is sent to any server.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const int _dailyReminderId = 1;
  static const int _monthlyBudgetId = 2;
  static const int _billReminderBaseId = 100;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static bool get isSupported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> init() async {
    if (!isSupported || _initialized) return;
    try {
      tz_data.initializeTimeZones();
      _setLocalTimeZoneFromOffset();

      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      );
      await _plugin.initialize(settings);
      _initialized = true;
    } catch (e) {
      Logger.log('Notification init failed', e);
    }
  }

  /// Picks a timezone location matching the device's current UTC offset so
  /// scheduled reminders fire at the expected local time (no network needed).
  void _setLocalTimeZoneFromOffset() {
    final offset = DateTime.now().timeZoneOffset.inMilliseconds;
    for (final location in tz.timeZoneDatabase.locations.values) {
      if (location.currentTimeZone.offset == offset) {
        tz.setLocalLocation(location);
        return;
      }
    }
  }

  Future<bool> requestPermissions() async {
    if (!isSupported) return false;
    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    return await ios?.requestPermissions(alert: true, badge: true, sound: true) ??
        false;
  }

  NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(
          'pocketflow_reminders',
          'Reminders',
          channelDescription: 'Expense and budget reminders',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      );

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  /// Repeats every day at [hour]:[minute].
  Future<void> scheduleDailyReminder({required int hour, required int minute}) async {
    if (!_initialized) return;
    try {
      await _plugin.zonedSchedule(
        _dailyReminderId,
        'Track your expenses 📝',
        "Don't forget to log today's spending in PocketFlow.",
        _nextInstanceOfTime(hour, minute),
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      Logger.log('Daily reminder scheduling failed', e);
    }
  }

  Future<void> cancelDailyReminder() => _plugin.cancel(_dailyReminderId);

  /// Repeats on the 1st of every month at 09:00.
  Future<void> scheduleMonthlyBudgetReminder() async {
    if (!_initialized) return;
    try {
      final now = tz.TZDateTime.now(tz.local);
      var scheduled = tz.TZDateTime(tz.local, now.year, now.month, 1, 9);
      if (scheduled.isBefore(now)) {
        scheduled = tz.TZDateTime(tz.local, now.year, now.month + 1, 1, 9);
      }
      await _plugin.zonedSchedule(
        _monthlyBudgetId,
        'New month, new budget 💰',
        'Review your budgets and plan this month with PocketFlow.',
        scheduled,
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfMonthAndTime,
      );
    } catch (e) {
      Logger.log('Monthly reminder scheduling failed', e);
    }
  }

  Future<void> cancelMonthlyBudgetReminder() => _plugin.cancel(_monthlyBudgetId);

  /// One-off bill reminder on [when] at 09:00.
  Future<void> scheduleBillReminder({
    required String title,
    required DateTime when,
  }) async {
    if (!_initialized) return;
    try {
      final scheduled =
          tz.TZDateTime(tz.local, when.year, when.month, when.day, 9);
      if (scheduled.isBefore(tz.TZDateTime.now(tz.local))) return;
      final id = _billReminderBaseId + (title.hashCode & 0x7FFF);
      await _plugin.zonedSchedule(
        id,
        'Bill reminder 🔔',
        '$title is due today.',
        scheduled,
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      Logger.log('Bill reminder scheduling failed', e);
    }
  }
}
