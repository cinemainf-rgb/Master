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

  // تقفيل الشهر (تصفير الأرباح والليمت)
  void _closeMonth() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('تقفيل الشهر', style: TextStyle(color: AppColors.primary)),
        content: const Text('هل أنت متأكد من تقفيل الشهر؟\nهيتم تصفير الأرباح والليمت للمحافظ، والفلوس هتفضل في الخزنة.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              // تصفير ليمت المحافظ
              final wallets = DbService.getWallets();
              for (var w in wallets) {
                w.usedLimit = 0;
                w.monthKey = DbService.getCurrentMonthKey();
                await DbService.saveWallet(w);
              }
              
              // تصفير عمولات المكن
              final machines = DbService.getMachines();
              for (var m in machines) {
                m.totalCommission = 0;
                await DbService.saveMachine(m);
              }

              // تصفير سجلات المبيعات/المصاريف/الديون (لو حابب)
              await Hive.box('operations').clear();
              await Hive.box('net_cards').clear();
              await Hive.box('expenses').clear();
              
              if (context.mounted) {
                Navigator.pop(context);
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

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(symbol: 'ج', decimalDigits: 0, locale: 'ar_EG');
    final hideText = '****';

    // حساب الأرباح
    double netCardsProfit = Hive.box('net_cards').values.fold(0.0, (sum, item) => sum + (item['price'] as num).toDouble());
    double machinesProfit = DbService.getTotalMachineCommissions();
    double posProfit = 0; // مبيعات المنتجات (لسه هيتحسب)
    
    // مصروفات
    double expenses = DbService.getTotalExpenses();
    
    // إجمالي الأرباح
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
            _buildSectionCard('كروت الشبكة (المايكروتيك)', netCardsProfit, Icons.router, Colors.orangeAccent, formatter),
            _buildSectionCard('الماكينات والعمولات', machinesProfit, Icons.point_of_sale, Colors.blueAccent, formatter),
            _buildSectionCard('المبيعات (الكاشير)', posProfit, Icons.shopping_cart, Colors.greenAccent, formatter),
            
            const SizedBox(height: 32),
            
            // زرار تقفيل الشهر
            SizedBox(
              width: double.infinity, height: 52,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
                onPressed: _closeMonth,
                icon: const Icon(Icons.lock_clock),
                label: const Text('تقفيل الشهر وتصفير الأرباح', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
