import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/theme_service.dart';
import '../../data/models/machine.dart';

class MachineRechargeDialog {
  static Future<bool> show({
    required BuildContext context,
    required Machine machine,
    required VoidCallback onDone,
  }) async {
    final amountCtrl = TextEditingController();
    bool done = false;
    final fmt = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0, locale: 'en_US');

    await showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (context, setSt) {
          double amount = double.tryParse(amountCtrl.text) ?? 0;

          return AlertDialog(
            backgroundColor: ThemeService.card(context),
            title: Text('${LanguageService.tr('شحن رصيد', 'Recharge')} - ${machine.name}', style: TextStyle(color: ThemeService.text(context), fontSize: 18)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ThemeService.bg(context),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(LanguageService.tr('الرصيد الحالي', 'Current Balance'), style: TextStyle(color: ThemeService.textLight(context))),
                      Text(fmt.format(machine.balance), style: TextStyle(fontWeight: FontWeight.bold, color: ThemeService.text(context))),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: LanguageService.tr('المبلغ', 'Amount'),
                    helperText: LanguageService.tr('هيتم خصمه من الخزنة', 'Will be deducted from cash'),
                  ),
                  onChanged: (v) => setSt(() {}),
                ),
                const SizedBox(height: 8),
                if (amount > 0)
                  Text(
                    '${LanguageService.tr('الرصيد بعد الشحن', 'New Balance')}: ${fmt.format(machine.balance + amount)}',
                    style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.bold),
                  ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c), child: Text(LanguageService.tr('إلغاء', 'Cancel'))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                onPressed: () async {
                  if (amount <= 0) return;
                  final err = await DbService.rechargeMachine(machine.id, amount);
                  if (err != null) {
                    if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(err), backgroundColor: AppColors.error));
                    return;
                  }
                  done = true;
                  onDone();
                  if (c.mounted) Navigator.pop(c);
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('تم الشحن ✅', 'Recharged ✅')), backgroundColor: AppColors.success));
                },
                child: Text(LanguageService.tr('شحن', 'Recharge')),
              ),
            ],
          );
        },
      ),
    );
    return done;
  }
}
