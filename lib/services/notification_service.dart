import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:remindskuyy/data/models/debt_item.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;
  bool _isAvailable = true;

  Future<void> initialize() async {
    if (_isInitialized) {
      return;
    }

    tz.initializeTimeZones();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    const settings = InitializationSettings(android: android, iOS: ios);

    try {
      await _plugin.initialize(settings);

      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (_) {
      _isAvailable = false;
    }

    _isInitialized = true;
  }

  Future<void> scheduleDebtReminder(DebtItem item) async {
    if (item.isPaid) {
      return;
    }

    await initialize();
    if (!_isAvailable) {
      return;
    }

    final reminderDate = item.dueDate.subtract(const Duration(days: 1));
    final scheduledAt = reminderDate.isAfter(DateTime.now())
        ? reminderDate
        : item.dueDate.subtract(const Duration(hours: 2));

    if (!scheduledAt.isAfter(DateTime.now())) {
      return;
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'debt_due_channel',
        'Debt Due Reminder',
        channelDescription: 'Pengingat hutang yang mendekati jatuh tempo',
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.zonedSchedule(
      _notificationId(item.id),
      'Reminder hutang: ${item.debtorName}',
      'Jatuh tempo ${_dateLabel(item.dueDate)} • Rp ${item.amount.toStringAsFixed(0)}',
      tz.TZDateTime.from(scheduledAt, tz.local),
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: null,
      payload: item.id,
    );
  }

  Future<void> cancelDebtReminder(String debtId) async {
    await initialize();
    if (!_isAvailable) {
      return;
    }
    await _plugin.cancel(_notificationId(debtId));
  }

  Future<void> rescheduleAll(List<DebtItem> debts) async {
    await initialize();
    if (!_isAvailable) {
      return;
    }
    await _plugin.cancelAll();
    for (final debt in debts) {
      await scheduleDebtReminder(debt);
    }
  }

  int _notificationId(String id) {
    return id.hashCode & 0x7fffffff;
  }

  String _dateLabel(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d/$m/${date.year}';
  }
}
