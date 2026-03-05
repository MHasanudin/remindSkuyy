import 'package:flutter/foundation.dart';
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

  bool get isLoading => _isLoading;
  List<DebtItem> get debts => List.unmodifiable(_debts);

  int get unpaidCount => _debts.where((item) => !item.isPaid).length;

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
    _sortDebts();

    _isLoading = false;
    notifyListeners();

    await _notificationService.rescheduleAll(
      _debts.where((e) => !e.isPaid).toList(),
    );
  }

  Future<void> addDebt(DebtItem draft) async {
    final item = draft.copyWith(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      createdAt: DateTime.now(),
    );
    _debts = [..._debts, item];
    _sortDebts();
    await _persist();
    await _notificationService.scheduleDebtReminder(item);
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

  Future<void> _persist() async {
    await _repository.saveAll(_debts);
  }

  void _sortDebts() {
    _debts.sort((a, b) {
      if (a.isPaid != b.isPaid) {
        return a.isPaid ? 1 : -1;
      }
      return a.dueDate.compareTo(b.dueDate);
    });
  }
}
