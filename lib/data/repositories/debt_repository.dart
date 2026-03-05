import 'dart:convert';

import 'package:remindskuyy/data/models/debt_item.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DebtRepository {
  static const _storageKey = 'debt_items_v1';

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
    await prefs.setString(_storageKey, jsonEncode(payload));
  }
}
