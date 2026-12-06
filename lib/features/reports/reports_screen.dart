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
  bool _hideBalance = false;

  @override
  void initState() {
    super.initState();
    _hideBalance = DbService.isBalanceHidden();
  }

  void _toggleHide() async {
    await DbService.setBalanceHidden(!_hideBalance);
    setState(() => _hideBalance = !_hideBalance);
  }

  // 🌟 دالة تقفيل الشهر (حقيقية)
  void _closeMonth() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('تقفيل الشهر (بدء شهر جديد)', style: TextStyle(color: AppColors.primary)),
        content: const Text('هل أنت متأكد؟\nهيتم تصفير ليمت المحافظ، وتصفير العمولات، وبدء سجل حركات جديد. الفلوس في الخزنة والمحافظ هتفضل زي ما هي.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              // 1. تصفير ليمت المحافظ
              final wallets = DbService.getWallets();
              for (var w in wallets) {
                w.usedLimit = 0;
                w.monthKey = DbService.getCurrentMonthKey();
                await DbService.saveWallet(w);
              }
              
              // 2. تصفير عمولات المكن
              final machines = DbService.getMachines();
              for (var m in machines) {
                m.totalCommission = 0;
                await DbService.saveMachine(m);
              }

              // 3. مسح سجل الحركات (العمليات) عشان التقارير تبدأ من صفر
              await Hive.box('operations').clear();
              
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تقفيل الشهر بنجاح ✅ تم بدء شهر جديد'), backgroundColor: AppColors.success));
                setState(() {}); // تحديث الأرقام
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
    final hideText = '****';

    // 🌟 حساب الأرباح الحقيقية من سجل العمليات
    double posProfit = 0;
    double netCardsProfit = 0;
    double machinesProfit = 0;

    if (Hive.isBoxOpen('operations')) {
      var ops = Hive.box('operations').values;
      for (var op in ops) {
        if (op['type'] == 'SALE') posProfit += (op['profit'] as num?)?.toDouble() ?? 0.0;
        if (op['type'] == 'NET_CARD') netCardsProfit += (op['amount'] as num?)?.toDouble() ?? 0.0;
        if (op['type'] == 'MACHINE') machinesProfit += (op['profit'] as num?)?.toDouble() ?? 0.0;
      }
    }
    
    // مصروفات
    double expenses = DbService.getTotalExpenses();
    
    // إجمالي الأرباح وصافي الدخل
    double totalProfits = netCardsProfit + machinesProfit + posProfit;
    double netIncome = totalProfits - expenses;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('التقارير والأرباح'),
        actions: [
          IconButton(icon: Icon(_hideBalance ? Icons.visibility_off : Icons.visibility, color: AppColors.primary), onPressed: _toggleHide),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // كارت صافي الربح
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(20)),
              child: Column(
                children: [
                  const Text('صافي الدخل (أرباح - مصروفات)', style: TextStyle(color: Colors.white70, fontSize: 16)),
                  const SizedBox(height: 8),
                  Text(_hideBalance ? hideText : formatter.format(netIncome), style: const TextStyle(color: AppColors.gold, fontSize: 32, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStat('إجمالي الأرباح', totalProfits, AppColors.success, formatter),
                      _buildStat('إجمالي المصروفات', expenses, AppColors.error, formatter),
                    ],
                  )
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            // تفصيل الأرباح
            const Text('أرباح الأقسام المستقلة', style: TextStyle(color: AppColors.primary, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _buildSectionCard('أرباح المبيعات (الكاشير)', posProfit, Icons.shopping_cart, Colors.greenAccent, formatter),
            _buildSectionCard('أرباح كروت الشبكة', netCardsProfit, Icons.router, Colors.orangeAccent, formatter),
            _buildSectionCard('عمولات المكن', machinesProfit, Icons.point_of_sale, Colors.blueAccent, formatter),
            
            const SizedBox(height: 32),
            
            // زرار تقفيل الشهر
            SizedBox(
              width: double.infinity, height: 52,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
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
        Text(_hideBalance ? '****' : formatter.format(value), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
      ],
    );
  }

  Widget _buildSectionCard(String title, double value, IconData icon, Color color, NumberFormat formatter) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
      child: Row(
        children: [
          CircleAvatar(backgroundColor: color.withOpacity(0.1), child: Icon(icon, color: color)),
          const SizedBox(width: 16),
          Expanded(child: Text(title, style: const TextStyle(color: AppColors.primary, fontSize: 16, fontWeight: FontWeight.bold))),
          Text(_hideBalance ? '****' : formatter.format(value), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18)),
        ],
      ),
    );
  }
}
