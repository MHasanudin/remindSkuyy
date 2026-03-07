import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:remindskuyy/data/models/debt_item.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static const String _dailySummaryKey = 'daily_summary_enabled';
  static const String _weeklySummaryKey = 'weekly_summary_enabled';
  static const int _dailySummaryId = 920001;
  static const int _weeklySummaryId = 920002;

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
      'Jatuh tempo ${_dateLabel(item.dueDate)} • Rp ${item.monthlyCost.toStringAsFixed(0)}',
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
    await _rescheduleSummaryNotifications(debts);
  }

  Future<bool> isDailySummaryEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_dailySummaryKey) ?? false;
  }

  Future<bool> isWeeklySummaryEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_weeklySummaryKey) ?? false;
  }

  Future<void> setDailySummaryEnabled(
    bool enabled,
    List<DebtItem> debts,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_dailySummaryKey, enabled);
    if (enabled) {
      await _scheduleDailySummary(debts);
      return;
    }
    await _plugin.cancel(_dailySummaryId);
  }

  Future<void> setWeeklySummaryEnabled(
    bool enabled,
    List<DebtItem> debts,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_weeklySummaryKey, enabled);
    if (enabled) {
      await _scheduleWeeklySummary(debts);
      return;
    }
    await _plugin.cancel(_weeklySummaryId);
  }

  Future<void> _rescheduleSummaryNotifications(List<DebtItem> debts) async {
    if (await isDailySummaryEnabled()) {
      await _scheduleDailySummary(debts);
    }
    if (await isWeeklySummaryEnabled()) {
      await _scheduleWeeklySummary(debts);
    }
  }

  Future<void> _scheduleDailySummary(List<DebtItem> debts) async {
    await initialize();
    if (!_isAvailable) {
      return;
    }

    final now = tz.TZDateTime.now(tz.local);
    var scheduleAt = tz.TZDateTime(tz.local, now.year, now.month, now.day, 7);
    if (!scheduleAt.isAfter(now)) {
      scheduleAt = scheduleAt.add(const Duration(days: 1));
    }

    final unpaidCount = debts.where((item) => !item.isPaid).length;
    final dueSoonCount = _dueSoonCount(debts);

    await _plugin.zonedSchedule(
      _dailySummaryId,
      'Ringkasan harian RemindSkuyy',
      '$unpaidCount cicilan aktif • $dueSoonCount jatuh tempo dekat',
      scheduleAt,
      _summaryDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> _scheduleWeeklySummary(List<DebtItem> debts) async {
    await initialize();
    if (!_isAvailable) {
      return;
    }

    final now = tz.TZDateTime.now(tz.local);
    var scheduleAt = tz.TZDateTime(tz.local, now.year, now.month, now.day, 8);
    while (scheduleAt.weekday != DateTime.monday || !scheduleAt.isAfter(now)) {
      scheduleAt = scheduleAt.add(const Duration(days: 1));
    }

    final unpaidCount = debts.where((item) => !item.isPaid).length;
    final totalActive = debts
        .where((item) => !item.isPaid)
        .fold<double>(0, (sum, item) => sum + item.monthlyCost);

    await _plugin.zonedSchedule(
      _weeklySummaryId,
      'Ringkasan mingguan RemindSkuyy',
      '$unpaidCount cicilan aktif • ${_currencyLabel(totalActive)} tagihan berjalan',
      scheduleAt,
      _summaryDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  NotificationDetails get _summaryDetails => const NotificationDetails(
    android: AndroidNotificationDetails(
      'summary_channel',
      'Debt Summary',
      channelDescription: 'Ringkasan pengingat hutang harian dan mingguan',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
    iOS: DarwinNotificationDetails(),
  );

  int _dueSoonCount(List<DebtItem> debts) {
    final now = DateTime.now();
    final soonLimit = now.add(const Duration(days: 3));
    return debts.where((item) {
      return !item.isPaid &&
          item.dueDate.isAfter(now) &&
          item.dueDate.isBefore(soonLimit);
    }).length;
  }

  String _currencyLabel(double amount) {
    return 'Rp ${amount.toStringAsFixed(0)}';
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
