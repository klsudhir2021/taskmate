// lib/services/notification_service.dart
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/task.dart' as model;

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tz.initializeTimeZones();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );

    // Request runtime permission on Android 13+
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
  }

  /// Schedule a reminder 30 minutes before [task.dueDate].
  /// If the due time is already past, no notification is scheduled.
  Future<int?> scheduleReminder(model.Task task) async {
    if (task.dueDate == null) return null;

    final remindAt = task.dueDate!.subtract(const Duration(minutes: 30));
    if (remindAt.isBefore(DateTime.now())) return null;

    final id = task.id.hashCode & 0x7FFFFFFF; // positive 32-bit int
    final scheduled = tz.TZDateTime.from(remindAt, tz.local);

    await _plugin.zonedSchedule(
      id,
      '⏰ ${task.title}',
      task.description ?? 'Due in 30 minutes',
      scheduled,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'taskmate_reminders',
          'Task reminders',
          channelDescription: 'Reminders before task deadlines',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
    return id;
  }

  Future<void> cancel(int id) => _plugin.cancel(id);

  Future<void> showNow(String title, String body) =>
      _plugin.show(
        DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'taskmate_general',
            'General',
            importance: Importance.defaultImportance,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
}
