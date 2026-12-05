import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  int _sales = 0, _expenses = 0;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final s = await StorageService.loadAllSales();
    final e = await StorageService.loadAllExpenses();
    final cur = monthKeyOf(DateTime.now());
    setState(() {
      _sales = s.where((x) => x['m'] == cur).fold<int>(0, (a, b) => a + (b['pr'] as int));
      _expenses = e.where((x) => x['m'] == cur).fold<int>(0, (a, b) => a + (b['a'] as int));
    });
  }

  Future<void> _addExpense() async {
    final c = TextEditingController();
    final n = TextEditingController();
    final v = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('اضافة مصروف', style: TextStyle(color: AppColors.gold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: c, keyboardType: TextInputType.number, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'المبلغ')),
            const SizedBox(height: 8),
            TextField(controller: n, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'ملاحظة')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('الغاء', style: TextStyle(color: Colors.white54))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('حفظ', style: TextStyle(color: AppColors.gold))),
        ],
      ),
    );
    if (v == true) {
      final amt = int.tryParse(c.text) ?? 0;
      if (amt > 0) await StorageService.saveMonthlyExpense(amt, n.text);
      _load();
    }
  }

  Future<void> _reset() async {
    final sp = await SharedPreferences.getInstance();
    final cur = monthKeyOf(DateTime.now());
    final s = await StorageService.loadAllSales();
    final e = await StorageService.loadAllExpenses();
    final newS = s.where((x) => x['m'] != cur).toList();
    final newE = e.where((x) => x['m'] != cur).toList();
    await sp.setString('sales_all', jsonEncode(newS));
    await sp.setString('expenses_all', jsonEncode(newE));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final net = _sales - _expenses;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            width: double.infinity, padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20)),
            child: Column(
              children: [
                Text('الصافي: $net', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.gold)),
                const SizedBox(height: 8),
                Text('المصاريف: $_expenses', style: const TextStyle(color: Colors.white)),
                Text('المبيعات: $_sales', style: const TextStyle(color: Colors.white)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, height: 48, child: ElevatedButton(onPressed: _addExpense, child: const Text('اضافة مصروف'))),
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, height: 48, child: OutlinedButton(style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.gold)), onPressed: _reset, child: const Text('تصفير الشهر الحالي فقط', style: TextStyle(color: AppColors.gold)))),
        ],
      ),
    );
  }
}
