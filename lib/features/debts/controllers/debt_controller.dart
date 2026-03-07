import 'package:flutter/foundation.dart';
import 'package:remindskuyy/core/constants/platform_catalog.dart';
import 'package:remindskuyy/data/models/debt_item.dart';
import 'package:remindskuyy/data/repositories/debt_repository.dart';
import 'package:remindskuyy/services/notification_service.dart';

class DebtController extends ChangeNotifier {
  DebtController({
    required DebtRepository repository,
    required NotificationService notificationService,
  }) : _repository = repository,
       _notificationService = notificationService;

  final DebtRepository _repository;
  final NotificationService _notificationService;

  bool _isLoading = true;
  List<DebtItem> _debts = [];
  bool _dailySummaryEnabled = false;
  bool _weeklySummaryEnabled = false;
  DateTime? _lastBackupAt;
  Map<String, double> _platformRates = PlatformCatalog.defaultRates();

  bool get isLoading => _isLoading;
  List<DebtItem> get debts => List.unmodifiable(_debts);
  bool get dailySummaryEnabled => _dailySummaryEnabled;
  bool get weeklySummaryEnabled => _weeklySummaryEnabled;
  DateTime? get lastBackupAt => _lastBackupAt;
  Map<String, double> get platformRates => Map.unmodifiable(_platformRates);

  DebtItem? findDebtById(String id) {
    for (final debt in _debts) {
      if (debt.id == id) {
        return debt;
      }
    }
    return null;
  }

  int get unpaidCount => _debts.where((item) => !item.isPaid).length;

  double getPlatformRate(String platform) {
    return _platformRates[platform] ?? 0;
  }

  int get dueSoonCount {
    final now = DateTime.now();
    final soonLimit = now.add(const Duration(days: 3));
    return _debts.where((item) {
      if (item.isPaid) {
        return false;
      }
      return item.dueDate.isAfter(now) && item.dueDate.isBefore(soonLimit);
    }).length;
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    await _notificationService.initialize();
    _debts = await _repository.getAll();
    _dailySummaryEnabled = await _notificationService.isDailySummaryEnabled();
    _weeklySummaryEnabled = await _notificationService.isWeeklySummaryEnabled();
    _lastBackupAt = await _repository.getLastBackupAt();
    _platformRates = await _repository.getPlatformRates();
    _sortDebts();

    _isLoading = false;
    notifyListeners();

    await _notificationService.rescheduleAll(
      _debts.where((e) => !e.isPaid).toList(),
    );
  }

  Future<void> addDebt(DebtItem draft) async {
    final now = DateTime.now();
    final baseId = now.microsecondsSinceEpoch.toString();
    final generated = List<DebtItem>.generate(draft.tenorMonths, (index) {
      final installment = index + 1;
      final dueDate = _addMonthsSafe(draft.loanDate, installment);

      return draft.copyWith(
        id: '${baseId}_$installment',
        createdAt: now,
        installmentNumber: installment,
        dueDate: dueDate,
        amount: draft.amount,
      );
    });

    _debts = [..._debts, ...generated];
    _sortDebts();
    await _persist();

    for (final item in generated) {
      await _notificationService.scheduleDebtReminder(item);
    }

    notifyListeners();
  }

  Future<void> updateDebt(DebtItem item) async {
    _debts = _debts.map((debt) => debt.id == item.id ? item : debt).toList();
    _sortDebts();
    await _persist();

    await _notificationService.cancelDebtReminder(item.id);
    if (!item.isPaid) {
      await _notificationService.scheduleDebtReminder(item);
    }
    notifyListeners();
  }

  Future<void> togglePaid(String id, bool paid) async {
    final current = _debts.firstWhere((item) => item.id == id);
    final updated = current.copyWith(isPaid: paid);
    await updateDebt(updated);
  }

  Future<void> deleteDebt(String id) async {
    _debts = _debts.where((item) => item.id != id).toList();
    await _persist();
    await _notificationService.cancelDebtReminder(id);
    notifyListeners();
  }

  Future<void> deleteDebtsByIds(List<String> ids) async {
    if (ids.isEmpty) {
      return;
    }

    final idSet = ids.toSet();
    _debts = _debts.where((item) => !idSet.contains(item.id)).toList();
    await _persist();

    for (final id in idSet) {
      await _notificationService.cancelDebtReminder(id);
    }

    notifyListeners();
  }

  Future<void> _persist() async {
    await _repository.saveAll(_debts);
    _lastBackupAt = await _repository.getLastBackupAt();
  }

  Future<String> exportJson() async {
    return _repository.exportJson(_debts);
  }

  Future<void> importJson(String rawJson) async {
    _debts = await _repository.importJson(rawJson);
    _sortDebts();
    _lastBackupAt = await _repository.getLastBackupAt();
    notifyListeners();
    await _notificationService.rescheduleAll(
      _debts.where((item) => !item.isPaid).toList(),
    );
  }

  Future<bool> restoreBackup() async {
    final hasBackup = await _repository.hasBackup();
    if (!hasBackup) {
      return false;
    }

    _debts = await _repository.restoreBackup();
    _sortDebts();
    _lastBackupAt = await _repository.getLastBackupAt();
    notifyListeners();
    await _notificationService.rescheduleAll(
      _debts.where((item) => !item.isPaid).toList(),
    );
    return true;
  }

  Future<void> setDailySummaryEnabled(bool enabled) async {
    _dailySummaryEnabled = enabled;
    notifyListeners();
    await _notificationService.setDailySummaryEnabled(enabled, _debts);
  }

  Future<void> setWeeklySummaryEnabled(bool enabled) async {
    _weeklySummaryEnabled = enabled;
    notifyListeners();
    await _notificationService.setWeeklySummaryEnabled(enabled, _debts);
  }

  Future<void> setPlatformRates(Map<String, double> rates) async {
    _platformRates = PlatformCatalog.normalizeRates(
      rates,
    ).map((key, value) => MapEntry(key, value.clamp(0, 100).toDouble()));
    notifyListeners();
    await _repository.savePlatformRates(_platformRates);
  }

  void _sortDebts() {
    _debts.sort((a, b) {
      if (a.isPaid != b.isPaid) {
        return a.isPaid ? 1 : -1;
      }
      return a.dueDate.compareTo(b.dueDate);
    });
  }

  DateTime _addMonthsSafe(DateTime date, int monthsToAdd) {
    final targetMonth = date.month + monthsToAdd;
    final targetYear = date.year + ((targetMonth - 1) ~/ 12);
    final normalizedMonth = ((targetMonth - 1) % 12) + 1;

    final maxDay = DateTime(targetYear, normalizedMonth + 1, 0).day;
    final day = date.day > maxDay ? maxDay : date.day;

    return DateTime(
      targetYear,
      normalizedMonth,
      day,
      date.hour,
      date.minute,
      date.second,
      date.millisecond,
      date.microsecond,
    );
  }
}
