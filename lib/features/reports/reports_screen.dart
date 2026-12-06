import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  double posProfit = 0.0;
  double totalExpenses = 0.0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      posProfit = 0.0;
      if (Hive.isBoxOpen('transactions')) {
        var ops = Hive.box('transactions').values;
        for (var op in ops) {
          if (op['type'] == 'SALE') {
            posProfit += (op['profit'] as num?)?.toDouble() ?? 0.0;
          }
        }
      }
      totalExpenses = DbService.getTotalExpenses();
    });
  }

  void _closeMonth() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('تقفيل الشهر', style: TextStyle(color: AppColors.primary)),
        content: const Text('هل أنت متأكد؟\nهيتم تصفير الأرباح والمصروفات لبدء شهر جديد. الفلوس في الخزنة هتفضل زي ما هي.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              await DbService.closeMonth();
              _loadData();
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تقفيل الشهر بنجاح ✅'), backgroundColor: AppColors.success));
              }
            },
            child: const Text('تأكيد', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(symbol: 'ج', decimalDigits: 0, locale: 'ar_EG');
    double netIncome = posProfit - totalExpenses;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('التقارير والأرباح')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              width: double.infinity,
              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(20)),
              child: Column(
                children: [
                  const Text('صافي الدخل (أرباح - مصروفات)', style: TextStyle(color: Colors.white70, fontSize: 16)),
                  const SizedBox(height: 8),
                  Text(formatter.format(netIncome), style: const TextStyle(color: AppColors.gold, fontSize: 32, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStat('أرباح المبيعات', posProfit, AppColors.success, formatter),
                      _buildStat('المصروفات', totalExpenses, AppColors.error, formatter),
                    ],
                  )
                ],
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity, height: 52,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                onPressed: _closeMonth,
                icon: const Icon(Icons.lock_clock),
                label: const Text('تقفيل الشهر (بدء شهر جديد)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildStat(String title, double value, Color color, NumberFormat formatter) {
    return Column(
      children: [
        Text(title, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        Text(formatter.format(value), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
      ],
    );
  }
}
