import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/privacy_service.dart';
import '../../core/services/theme_service.dart';

class DashboardAssetsSheet {
  static void show(BuildContext context, bool isHide) {
    final breakdown = DbService.getAssetsBreakdown();
    final fmt = NumberFormat('#,##0', 'en_US');

    String labelFor(String key) {
      switch (key) {
        case 'cash':
          return LanguageService.tr('الخزنة (الكاش)', 'Cash Drawer');
        case 'wallets':
          return LanguageService.tr('المحافظ', 'Wallets');
        case 'inventory':
          return LanguageService.tr(
              'المخزون (سعر الشراء)', 'Inventory (Buy Price)');
        case 'machines':
          return LanguageService.tr('أرصدة المكن', 'Machines Balances');
        case 'debts':
          return LanguageService.tr('ديون العملاء', 'Customer Debts');
        default:
          return key;
      }
    }

    IconData iconFor(String key) {
      switch (key) {
        case 'cash':
          return Icons.account_balance_wallet_rounded;
        case 'wallets':
          return Icons.phone_android_rounded;
        case 'inventory':
          return Icons.inventory_2_rounded;
        case 'machines':
          return Icons.point_of_sale_rounded;
        case 'debts':
          return Icons.receipt_long_rounded;
        default:
          return Icons.circle;
      }
    }

    Color colorFor(String key) {
      switch (key) {
        case 'cash':
          return AppColors.success;
        case 'wallets':
          return AppColors.info;
        case 'inventory':
          return AppColors.warning;
        case 'machines':
          return AppColors.primary;
        case 'debts':
          return AppColors.error;
        default:
          return AppColors.primary;
      }
    }

    final total =
        breakdown.values.fold<double>(0.0, (sum, v) => sum + v);

    showModalBottomSheet(
      context: context,
      backgroundColor: ThemeService.bg(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (c) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
        decoration: BoxDecoration(
          color: ThemeService.bg(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: ThemeService.border(context),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.account_balance_rounded,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        LanguageService.tr(
                            'تفاصيل الأصول', 'Assets Breakdown'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: ThemeService.text(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        LanguageService.tr(
                            'نظرة كاملة على أصولك', 'Full view of your assets'),
                        style: TextStyle(
                          fontSize: 12,
                          color: ThemeService.textMuted(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF14C8B8), Color(0xFF0A8E82)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.35),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    LanguageService.tr('الإجمالي', 'Total'),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    (PrivacyService.hide.value || isHide)
                        ? '****'
                        : '${fmt.format(total)} ${LanguageService.tr('ج', 'EGP')}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ...breakdown.entries.map((e) {
              final color = colorFor(e.key);
              final pct = total > 0 ? (e.value / total * 100) : 0.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: ThemeService.surface(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: ThemeService.border(context),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(iconFor(e.key), color: color, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              labelFor(e.key),
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: ThemeService.text(context),
                              ),
                            ),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: pct / 100,
                                minHeight: 4,
                                backgroundColor: color.withOpacity(0.12),
                                valueColor: AlwaysStoppedAnimation(color),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${pct.toStringAsFixed(1)}%',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: ThemeService.textMuted(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        (PrivacyService.hide.value || isHide)
                            ? '****'
                            : fmt.format(e.value),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }
}
