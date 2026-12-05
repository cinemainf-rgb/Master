import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

String monthKeyOf(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';
String monthLabel(String k) {
  final p = k.split('-');
  const ms = ['', 'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
  final mi = int.tryParse(p[1]) ?? 1;
  return '${ms[mi]} ${p[0]}';
}

int _toInt(dynamic v) {
  if (v is int) return v;
  if (v is double) return v.toInt();
  if (v is String) return int.tryParse(v) ?? 0;
  if (v is num) return v.toInt();
  return 0;
}

class StorageService {
  static Future<void> saveMonthlySale(String profile, int count) async {
    final sp = await SharedPreferences.getInstance();
    final month = monthKeyOf(DateTime.now());
    List<Map<String, dynamic>> all = [];
    final raw = sp.getString('sales_all');
    if (raw != null && raw.isNotEmpty) {
      try { all = List<Map<String, dynamic>>.from(jsonDecode(raw)); } catch (_) {}
    }
    final price = _toInt(profile);
    for (int i = 0; i < count; i++) {
      all.add({'m': month, 'p': profile, 'pr': price, 'd': DateTime.now().millisecondsSinceEpoch});
    }
    await sp.setString('sales_all', jsonEncode(all));
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final oldCount = sp.getInt('sales_${today}_count') ?? 0;
    final oldSum = sp.getInt('sales_${today}_sum') ?? 0;
    await sp.setInt('sales_${today}_count', oldCount + count);
    await sp.setInt('sales_${today}_sum', oldSum + (price * count));
  }

  static Future<List<Map<String, dynamic>>> loadAllSales() async {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString('sales_all');
    if (raw == null || raw.isEmpty) return [];
    try { return List<Map<String, dynamic>>.from(jsonDecode(raw)); } catch (_) { return []; }
  }

  static Future<void> saveMonthlyExpense(int amount, String note) async {
    final sp = await SharedPreferences.getInstance();
    final month = monthKeyOf(DateTime.now());
    List<Map<String, dynamic>> all = [];
    final raw = sp.getString('expenses_all');
    if (raw != null && raw.isNotEmpty) {
      try { all = List<Map<String, dynamic>>.from(jsonDecode(raw)); } catch (_) {}
    }
    all.add({'m': month, 'a': amount, 'n': note, 'd': DateTime.now().millisecondsSinceEpoch});
    await sp.setString('expenses_all', jsonEncode(all));
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final old = sp.getInt('expenses_${today}') ?? 0;
    await sp.setInt('expenses_${today}', old + amount);
  }

  static Future<List<Map<String, dynamic>>> loadAllExpenses() async {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString('expenses_all');
    if (raw == null || raw.isEmpty) return [];
    try { return List<Map<String, dynamic>>.from(jsonDecode(raw)); } catch (_) { return []; }
  }
}
