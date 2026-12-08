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
  bool _hide = false;

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(symbol: 'ج', decimalDigits: 0, locale: 'ar_EG');
    final hideText = '****';

    // حساب الأرباح لكل قسم
    double posProfit = 0.0;
    double machineProfit = 0.0;
    double netCardProfit = 0.0;
    double walletProfit = 0.0; // 🌟 ضفنا أرباح المحافظ

    if (Hive.isBoxOpen('transactions')) {
      var ops = Hive.box('transactions').values;
      for (var op in ops) {
        if (op['type'] == 'SALE') posProfit += (op['profit'] as num?)?.toDouble() ?? 0.0;
        if (op['type'] == 'MACHINE') machineProfit += (op['profit'] as num?)?.toDouble() ?? 0.0;
        if (op['type'] == 'NET_CARD') netCardProfit += (op['amount'] as num?)?.toDouble() ?? 0.0;
        if (op['type'] == 'WALLET_IN' || op['type'] == 'WALLET_OUT') walletProfit += (op['profit'] as num?)?.toDouble() ?? 0.0;
      }
    }
    
    // حساب المصروفات
    double expenses = DbService.getTotalExpenses();
    
    // إجمالي الأرباح وصافي الدخل
    double totalProfits = posProfit + machineProfit + netCardProfit + walletProfit;
    double netIncome = totalProfits - expenses;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('التقارير والأرباح', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(_hide ? Icons.visibility_off : Icons.visibility, color: AppColors.primary), 
            onPressed: () => setState(() => _hide = !_hide)
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // كارت صافي الدخل
            Container(
              padding: const EdgeInsets.all(24),
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))],
              ),
              child: Column(
                children: [
                  const Text('صافي الدخل (أرباح - مصروفات)', style: TextStyle(color: Colors.white70, fontSize: 16)),
                  const SizedBox(height: 8),
                  Text(_hide ? hideText : formatter.format(netIncome), style: const TextStyle(color: AppColors.gold, fontSize: 36, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStat('إجمالي الأرباح', totalProfits, AppColors.success, formatter, _hide),
                      _buildStat('إجمالي المصروفات', expenses, AppColors.error, formatter, _hide),
                    ],
                  )
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            // تفصيل الأرباح
            const Text('تفاصيل أرباح الأقسام', style: TextStyle(color: AppColors.primary, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _buildSectionCard('أرباح المبيعات (الكاشير)', posProfit, Icons.shopping_cart, Colors.green, formatter, _hide),
            _buildSectionCard('أرباح المكن (العمولات)', machineProfit, Icons.point_of_sale, Colors.blue, formatter, _hide),
            _buildSectionCard('أرباح المحافظ (العمولات)', walletProfit, Icons.account_balance_wallet, Colors.purple, formatter, _hide), // 🌟
            _buildSectionCard('أرباح كروت الشبكة', netCardProfit, Icons.wifi, Colors.orange, formatter, _hide),
            
            const SizedBox(height: 32),
            
            // زرار تقفيل الشهر
            SizedBox(
              width: double.infinity, height: 55,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error, 
                  foregroundColor: Colors.white, 
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))
                ),
                onPressed: () => _showCloseMonthDialog(context),
                icon: const Icon(Icons.lock_clock),
                label: const Text('تقفيل الشهر (بدء شهر جديد)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildStat(String title, double value, Color color, NumberFormat formatter, bool hide) {
    return Column(
      children: [
        Text(title, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        Text(hide ? '****' : formatter.format(value), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18)),
      ],
    );
  }

  Widget _buildSectionCard(String title, double value, IconData icon, Color color, NumberFormat formatter, bool hide) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white, 
        borderRadius: BorderRadius.circular(16), 
        border: Border.all(color: Colors.black12)
      ),
      child: Row(
        children: [
          CircleAvatar(backgroundColor: color.withOpacity(0.1), child: Icon(icon, color: color)),
          const SizedBox(width: 16),
          Expanded(child: Text(title, style: const TextStyle(color: AppColors.primary, fontSize: 16, fontWeight: FontWeight.bold))),
          Text(hide ? '****' : formatter.format(value), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18)),
        ],
      ),
    );
  }

  void _showCloseMonthDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('تقفيل الشهر', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
        content: const Text('هل أنت متأكد؟\nهيتم تصفير الأرباح والمصروفات والحركات لبدء شهر جديد. الفلوس في الخزنة والمحافظ هتفضل زي ما هي.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              await DbService.closeMonth();
              if (c.mounted) Navigator.pop(c);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تقفيل الشهر بنجاح ✅'), backgroundColor: AppColors.success));
                setState(() {});
              }
            },
            child: const Text('تأكيد', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }
}
