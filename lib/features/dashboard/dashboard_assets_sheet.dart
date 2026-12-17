import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/privacy_service.dart';
import '../../core/services/theme_service.dart';

class DashboardAssetsSheet {
  static void show(BuildContext context, bool isHide) {
    final breakdown = DbService.getAssetsBreakdown();
    final fmt = NumberFormat('#,##0', 'en_US');
    showModalBottomSheet(
      context: context,
      backgroundColor: ThemeService.bg(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(LanguageService.tr('تفاصيل الأصول', 'Assets Breakdown'), style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: ThemeService.text(context))),
            const SizedBox(height: 16),
            ...breakdown.entries.map((e) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(e.key, style: TextStyle(fontSize: 16, color: ThemeService.text(context))),
                  Text(
                    (PrivacyService.hide.value || isHide) ? '****' : '${fmt.format(e.value)} ${LanguageService.tr('ج', 'EGP')}',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: ThemeService.text(context)),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }
}
