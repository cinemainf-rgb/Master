import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/privacy_service.dart';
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
        return ValueListenableBuilder<bool>(
          valueListenable: PrivacyService.hide,
          builder: (context, privacyHide, __) {
            final formatter = NumberFormat.currency(
              symbol: LanguageService.tr('ج', 'EGP'),
              decimalDigits: 0,
              locale: 'en_US',
            );
            final hideText = '****';
            final isHide = _hide || privacyHide;

            double posProfit = 0.0;
            double machineProfit = 0.0;
            double netCardProfit = 0.0;
            double walletProfit = 0.0;
            double todaySales = 0.0;
            double todayExpenses = 0.0;
            double todayProfit = 0.0;
            final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

            if (Hive.isBoxOpen('transactions')) {
              var ops = Hive.box('transactions').values;
              for (var op in ops) {
                final profit = (op['profit'] as num?)?.toDouble() ?? 0.0;
                final amount = (op['amount'] as num?)?.toDouble() ?? 0.0;
                final date = (op['date'] ?? '').toString();
                if (op['type'] == 'SALE') posProfit += profit;
                if (op['type'] == 'MACHINE') machineProfit += profit;
                if (op['type'] == 'NET_CARD' || op['type'] == 'NET_CARD_RENEW') {
                  netCardProfit += profit;
                }
                if (op['type'] == 'WALLET_IN' || op['type'] == 'WALLET_OUT') {
                  walletProfit += profit;
                }
                if (date.startsWith(today)) {
                  if (op['type'] == 'SALE') todaySales += amount;
                  if (op['type'] != 'EXPENSE') todayProfit += profit;
                }
              }
            }

            double expenses = DbService.getTotalExpenses();
            for (final e in DbService.getExpenses()) {
              if (e.date.startsWith(today)) todayExpenses += e.amount;
            }
            todayProfit -= todayExpenses;

            double totalProfits =
                posProfit + machineProfit + netCardProfit + walletProfit;
            double netIncome = totalProfits - expenses;

            return Scaffold(
              backgroundColor: ThemeService.bg(context),
              appBar: AppBar(
                title: Text(
                  LanguageService.tr('التقارير والأرباح', 'Reports & Profits'),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: ThemeService.text(context),
                    fontSize: 18,
                  ),
                ),
                actions: [
                  IconButton(
                    icon: Icon(
                      _hide
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      color: AppColors.primary,
                    ),
                    onPressed: () => setState(() => _hide = !_hide),
                  ),
                ],
              ),
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(22),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: netIncome >= 0
                              ? [
                                  const Color(0xFF14C8B8),
                                  const Color(0xFF0A8E82),
                                  const Color(0xFF065E56)
                                ]
                              : [
                                  const Color(0xFFEF4444),
                                  const Color(0xFF991B1B)
                                ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: (netIncome >= 0
                                    ? AppColors.primary
                                    : AppColors.error)
                                .withOpacity(0.4),
                            blurRadius: 24,
                            offset: const Offset(0, 12),
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  netIncome >= 0
                                      ? Icons.trending_up_rounded
                                      : Icons.trending_down_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  LanguageService.tr(
                                    'صافي الدخل (أرباح - مصروفات)',
                                    'Net Income (Profits - Expenses)',
                                  ),
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            isHide ? hideText : formatter.format(netIncome),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 36,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _stat(
                                LanguageService.tr(
                                    'إجمالي الأرباح', 'Total Profits'),
                                totalProfits,
                                Colors.greenAccent,
                                formatter,
                                isHide,
                              ),
                              Container(
                                width: 1,
                                height: 36,
                                color: Colors.white24,
                              ),
                              _stat(
                                LanguageService.tr(
                                    'إجمالي المصروفات', 'Total Expenses'),
                                expenses,
                                Colors.redAccent,
                                formatter,
                                isHide,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _sectionHeader(
                      context,
                      LanguageService.tr('ملخص اليوم', "Today's Summary"),
                      Icons.today_rounded,
                      AppColors.info,
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: ThemeService.surface(context),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: ThemeService.border(context)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _todayStat(
                                  context,
                                  icon: Icons.trending_up_rounded,
                                  label: LanguageService.tr(
                                      'مبيعات', 'Sales'),
                                  value: todaySales,
                                  color: AppColors.success,
                                  fmt: formatter,
                                  hide: isHide,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _todayStat(
                                  context,
                                  icon: Icons.trending_down_rounded,
                                  label: LanguageService.tr(
                                      'مصروفات', 'Expenses'),
                                  value: todayExpenses,
                                  color: AppColors.error,
                                  fmt: formatter,
                                  hide: isHide,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _todayStat(
                                  context,
                                  icon: Icons.diamond_rounded,
                                  label: LanguageService.tr('صافي', 'Net'),
                                  value: todayProfit,
                                  color: todayProfit >= 0
                                      ? AppColors.success
                                      : AppColors.error,
                                  fmt: formatter,
                                  hide: isHide,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _sectionHeader(
                      context,
                      LanguageService.tr(
                          'تفاصيل أرباح الأقسام', 'Profits Breakdown'),
                      Icons.pie_chart_rounded,
                      AppColors.primary,
                    ),
                    const SizedBox(height: 12),
                    _sectionCard(
                      context,
                      LanguageService.tr(
                          'أرباح المبيعات (الكاشير)', 'Sales Profit (Cashier)'),
                      posProfit,
                      Icons.storefront_rounded,
                      AppColors.primary,
                      formatter,
                      isHide,
                    ),
                    const SizedBox(height: 10),
                    _sectionCard(
                      context,
                      LanguageService.tr(
                          'أرباح المكن (العمولات)', 'Machines Profit (Commissions)'),
                      machineProfit,
                      Icons.point_of_sale_rounded,
                      AppColors.warning,
                      formatter,
                      isHide,
                    ),
                    const SizedBox(height: 10),
                    _sectionCard(
                      context,
                      LanguageService.tr(
                          'أرباح المحافظ (العمولات)', 'Wallets Profit (Commissions)'),
                      walletProfit,
                      Icons.account_balance_wallet_rounded,
                      AppColors.info,
                      formatter,
                      isHide,
                    ),
                    const SizedBox(height: 10),
                    _sectionCard(
                      context,
                      LanguageService.tr(
                          'إيرادات كروت الشبكة', 'Network Cards Revenue'),
                      netCardProfit,
                      Icons.wifi_rounded,
                      const Color(0xFF8B5CF6),
                      formatter,
                      isHide,
                    ),
                    const SizedBox(height: 32),
                    _sectionHeader(
                      context,
                      LanguageService.tr(
                          'إقفال الفترات', 'Close Periods'),
                      Icons.lock_clock_rounded,
                      AppColors.error,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.warning,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () => _showCloseDayDialog(context),
                            icon: const Icon(Icons.today_rounded, size: 18),
                            label: Text(
                              LanguageService.tr('تقفيل اليوم', 'Close Day'),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.error,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () => _showCloseMonthDialog(context),
                            icon: const Icon(Icons.lock_clock_rounded, size: 18),
                            label: Text(
                              LanguageService.tr('تقفيل الشهر', 'Close Month'),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _sectionHeader(
      BuildContext context, String title, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: ThemeService.text(context),
          ),
        ),
      ],
    );
  }

  Widget _stat(String title, double value, Color color, NumberFormat formatter,
      bool hide) {
    return Column(
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          hide ? '****' : formatter.format(value),
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w900,
            fontSize: 17,
          ),
        ),
      ],
    );
  }

  Widget _todayStat(
    BuildContext context, {
    required IconData icon,
    required String label,
    required double value,
    required Color color,
    required NumberFormat fmt,
    required bool hide,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withOpacity(0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(height: 8),
          Text(
            hide ? '****' : fmt.format(value),
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: color,
              fontSize: 12.5,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: ThemeService.textMuted(context),
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _sectionCard(
    BuildContext context,
    String title,
    double value,
    IconData icon,
    Color color,
    NumberFormat formatter,
    bool hide,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ThemeService.surface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ThemeService.border(context)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: ThemeService.text(context),
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            hide ? '****' : formatter.format(value),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  void _showCloseDayDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: ThemeService.surface(c),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.warning.withOpacity(0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.today_rounded,
                  color: AppColors.warning, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                LanguageService.tr('تقفيل اليوم', 'Close Day'),
                style: TextStyle(
                  color: ThemeService.text(c),
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          LanguageService.tr(
            'هل أنت متأكد؟\nهيتم تصفير مبيعات ومصروفات وعمولات اليوم فقط.\nالخزنة والمحافظ وأرصدة المكن هتفضل زي ما هي.',
            'Are you sure?\nOnly today\'s sales, expenses and commissions will be cleared.\nCash, wallets and machine balances remain.',
          ),
          style: TextStyle(
            color: ThemeService.text(c),
            fontSize: 13,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(LanguageService.tr('إلغاء', 'Cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.warning),
            onPressed: () async {
              await DbService.closeDay();
              if (c.mounted) Navigator.pop(c);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(LanguageService.tr(
                      'تم تقفيل اليوم بنجاح', 'Day closed successfully')),
                  backgroundColor: AppColors.success,
                  behavior: SnackBarBehavior.floating,
                  margin: const EdgeInsets.all(16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ));
                setState(() {});
              }
            },
            child: Text(LanguageService.tr('تأكيد', 'Confirm')),
          ),
        ],
      ),
    );
  }

  void _showCloseMonthDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: ThemeService.surface(c),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.lock_clock_rounded,
                  color: AppColors.error, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                LanguageService.tr('تقفيل الشهر', 'Close Month'),
                style: TextStyle(
                  color: ThemeService.text(c),
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          LanguageService.tr(
            'هل أنت متأكد؟\nهيتم تصفير الأرباح والمصروفات والحركات لبدء شهر جديد.\nالفلوس في الخزنة والمحافظ هتفضل زي ما هي.',
            'Are you sure?\nProfits, expenses and transactions will be cleared for a new month.\nCash and wallets remain.',
          ),
          style: TextStyle(
            color: ThemeService.text(c),
            fontSize: 13,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(LanguageService.tr('إلغاء', 'Cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              await DbService.closeMonth();
              if (c.mounted) Navigator.pop(c);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(LanguageService.tr(
                      'تم تقفيل الشهر بنجاح', 'Month closed successfully')),
                  backgroundColor: AppColors.success,
                  behavior: SnackBarBehavior.floating,
                  margin: const EdgeInsets.all(16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ));
                setState(() {});
              }
            },
            child: Text(LanguageService.tr('تأكيد', 'Confirm')),
          ),
        ],
      ),
    );
  }
}
