import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/theme_service.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  bool _hide = false;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ThemeService.isDark,
      builder: (context, isDark, _) {
        final formatter = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0, locale: 'en_US');
        final hideText = '****';

        double posProfit = 0.0;
        double machineProfit = 0.0;
        double netCardProfit = 0.0;
        double walletProfit = 0.0;

        if (Hive.isBoxOpen('transactions')) {
          var ops = Hive.box('transactions').values;
          for (var op in ops) {
            if (op['type'] == 'SALE') posProfit += (op['profit'] as num?)?.toDouble() ?? 0.0;
            if (op['type'] == 'MACHINE') machineProfit += (op['profit'] as num?)?.toDouble() ?? 0.0;
            if (op['type'] == 'NET_CARD' || op['type'] == 'NET_CARD_RENEW') netCardProfit += (op['profit'] as num?)?.toDouble() ?? (op['amount'] as num?)?.toDouble() ?? 0.0;
            if (op['type'] == 'WALLET_IN' || op['type'] == 'WALLET_OUT') walletProfit += (op['profit'] as num?)?.toDouble() ?? 0.0;
          }
        }

        double expenses = DbService.getTotalExpenses();
        double totalProfits = posProfit + machineProfit + netCardProfit + walletProfit;
        double netIncome = totalProfits - expenses;

        return Scaffold(
          backgroundColor: ThemeService.bg(context),
          appBar: AppBar(
            title: Text(LanguageService.tr('التقارير والأرباح', 'Reports & Profits'), style: TextStyle(fontWeight: FontWeight.bold, color: ThemeService.text(context))),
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
                Container(
                  padding: const EdgeInsets.all(24),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 15, offset: const Offset(0, 8))],
                  ),
                  child: Column(
                    children: [
                      Text(LanguageService.tr('صافي الدخل (أرباح - مصروفات)', 'Net Income (Profits - Expenses)'), style: const TextStyle(color: Colors.white70, fontSize: 16)),
                      const SizedBox(height: 8),
                      Text(_hide ? hideText : formatter.format(netIncome), style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStat(LanguageService.tr('إجمالي الأرباح', 'Total Profits'), totalProfits, Colors.greenAccent, formatter, _hide),
                          _buildStat(LanguageService.tr('إجمالي المصروفات', 'Total Expenses'), expenses, Colors.redAccent, formatter, _hide),
                        ],
                      )
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                Text(LanguageService.tr('تفاصيل أرباح الأقسام', 'Profits Breakdown'), style: const TextStyle(color: AppColors.primary, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                _buildSectionCard(context, LanguageService.tr('أرباح المبيعات (الكاشير)', 'Sales Profit (Cashier)'), posProfit, Icons.storefront, Colors.green, formatter, _hide),
                _buildSectionCard(context, LanguageService.tr('أرباح المكن (العمولات)', 'Machines Profit (Commissions)'), machineProfit, Icons.point_of_sale, Colors.blue, formatter, _hide),
                _buildSectionCard(context, LanguageService.tr('أرباح المحافظ (العمولات)', 'Wallets Profit (Commissions)'), walletProfit, Icons.account_balance_wallet, Colors.purple, formatter, _hide),
                _buildSectionCard(context, LanguageService.tr('أرباح كروت الشبكة', 'Network Cards Profit'), netCardProfit, Icons.wifi, Colors.orange, formatter, _hide),

                const SizedBox(height: 32),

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
                    label: Text(LanguageService.tr('تقفيل الشهر (بدء شهر جديد)', 'Close Month (Start New Month)'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                )
              ],
            ),
          ),
        );
      },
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

  Widget _buildSectionCard(BuildContext context, String title, double value, IconData icon, Color color, NumberFormat formatter, bool hide) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ThemeService.card(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ThemeService.border(context))
      ),
      child: Row(
        children: [
          CircleAvatar(backgroundColor: color.withOpacity(0.1), child: Icon(icon, color: color)),
          const SizedBox(width: 16),
          Expanded(child: Text(title, style: TextStyle(color: ThemeService.text(context), fontSize: 16, fontWeight: FontWeight.bold))),
          Text(hide ? '****' : formatter.format(value), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18)),
        ],
      ),
    );
  }

  void _showCloseMonthDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: ThemeService.card(c),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(LanguageService.tr('تقفيل الشهر', 'Close Month'), style: TextStyle(color: ThemeService.text(c), fontWeight: FontWeight.bold)),
        content: Text(LanguageService.tr('هل أنت متأكد؟\nهيتم تصفير الأرباح والمصروفات والحركات لبدء شهر جديد. الفلوس في الخزنة والمحافظ هتفضل زي ما هي.', 'Are you sure?\nProfits, expenses and transactions will be cleared for a new month. Cash and wallets remain.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(LanguageService.tr('إلغاء', 'Cancel'), style: const TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              await DbService.closeMonth();
              if (c.mounted) Navigator.pop(c);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('تم تقفيل الشهر بنجاح ✅', 'Month closed successfully ✅')), backgroundColor: AppColors.success));
                setState(() {});
              }
            },
            child: Text(LanguageService.tr('تأكيد', 'Confirm'), style: const TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }
}
