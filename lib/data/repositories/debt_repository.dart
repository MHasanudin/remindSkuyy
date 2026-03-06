import 'dart:convert';

import 'package:remindskuyy/data/models/debt_item.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DebtRepository {
  static const _storageKey = 'debt_items_v1';
  static const _backupKey = 'debt_items_backup_v1';
  static const _backupAtKey = 'debt_items_backup_at_v1';

  Future<List<DebtItem>> getAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) {
      return [];
    }

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => DebtItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveAll(List<DebtItem> debts) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = debts.map((item) => item.toJson()).toList();
    final encoded = jsonEncode(payload);
    await prefs.setString(_storageKey, encoded);
    await prefs.setString(_backupKey, encoded);
    await prefs.setString(_backupAtKey, DateTime.now().toIso8601String());
  }

  Future<String> exportJson(List<DebtItem> debts) async {
    final payload = debts.map((item) => item.toJson()).toList();
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<List<DebtItem>> importJson(String rawJson) async {
    final decoded = jsonDecode(rawJson);
    if (decoded is! List) {
      throw const FormatException('Format JSON tidak valid.');
    }

    final items = decoded
        .map((item) => DebtItem.fromJson(item as Map<String, dynamic>))
        .toList();
    await saveAll(items);
    return items;
  }

  Future<DateTime?> getLastBackupAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_backupAtKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    return DateTime.tryParse(raw);
  }

  Future<bool> hasBackup() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_backupKey);
    return raw != null && raw.isNotEmpty;
  }

  Future<List<DebtItem>> restoreBackup() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_backupKey);
    if (raw == null || raw.isEmpty) {
      return [];
    }

    final decoded = jsonDecode(raw) as List<dynamic>;
    final items = decoded
        .map((item) => DebtItem.fromJson(item as Map<String, dynamic>))
        .toList();
    await saveAll(items);
    return items;
  }
}
