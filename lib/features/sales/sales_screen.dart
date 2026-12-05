import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/storage_service.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});
  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  List<Map<String, dynamic>> _sales = [];
  List<Map<String, dynamic>> _expenses = [];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final s = await StorageService.loadAllSales();
    final e = await StorageService.loadAllExpenses();
    setState(() { _sales = s; _expenses = e; });
  }

  @override
  Widget build(BuildContext context) {
    final cur = monthKeyOf(DateTime.now());
    final curSales = _sales.where((e) => e['m'] == cur).toList();
    final curExp = _expenses.where((e) => e['m'] == cur).toList();
    final curTotal = curSales.fold<int>(0, (a, b) => a + (b['pr'] as int));
    final curExpTotal = curExp.fold<int>(0, (a, b) => a + (b['a'] as int));
    final curNet = curTotal - curExpTotal;
    final months = {..._sales.map((e) => e['m'].toString()), ..._expenses.map((e) => e['m'].toString())}.toList()..sort((a, b) => b.compareTo(a));
    if (months.isEmpty) months.add(cur);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            width: double.infinity, padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20)),
            child: Column(
              children: [
                Text('مبيعات ${monthLabel(cur)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 12),
                Text('${curSales.length} كارت', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.gold)),
                Text('$curTotal جنيه مبيعات', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                Text('$curExpTotal جنيه مصاريف', style: const TextStyle(fontSize: 16, color: Colors.white54)),
                Text('الصافي: $curNet', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: curNet >= 0 ? AppColors.success : AppColors.error)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Align(alignment: Alignment.centerRight, child: Text('تقارير الشهور', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.gold))),
          const SizedBox(height: 10),
          ...months.map((m) {
            final ms = _sales.where((e) => e['m'] == m).toList();
            final me = _expenses.where((e) => e['m'] == m).toList();
            final tot = ms.fold<int>(0, (a, b) => a + (b['pr'] as int));
            final exp = me.fold<int>(0, (a, b) => a + (b['a'] as int));
            final net = tot - exp;
            return Container(
              margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(monthLabel(m), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(color: net >= 0 ? AppColors.success : AppColors.error, borderRadius: BorderRadius.circular(20)),
                        child: Text(net >= 0 ? 'مكسب $net ج' : 'خسارة ${-net} ج', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('المبيعات: $tot ج - المصاريف: $exp ج', style: const TextStyle(color: Colors.white54)),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
