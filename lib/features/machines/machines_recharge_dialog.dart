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
    final fmt = NumberFormat.currency(
      symbol: LanguageService.tr('ج', 'EGP'),
      decimalDigits: 0,
      locale: 'en_US',
    );

    await showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (context, setSt) {
          double amount = double.tryParse(amountCtrl.text) ?? 0;

          return AlertDialog(
            backgroundColor: ThemeService.surface(context),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.success.withOpacity(0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.add_card_rounded,
                      color: AppColors.success, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        LanguageService.tr('شحن رصيد', 'Recharge'),
                        style: TextStyle(
                          color: ThemeService.text(context),
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        machine.name,
                        style: const TextStyle(
                          color: AppColors.success,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: ThemeService.bg(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: ThemeService.border(context)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.account_balance_wallet_rounded,
                              color: AppColors.primary, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            LanguageService.tr(
                                'الرصيد الحالي', 'Current Balance'),
                            style: TextStyle(
                              color: ThemeService.textMuted(context),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        fmt.format(machine.balance),
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: ThemeService.text(context),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  style: TextStyle(
                      color: ThemeService.text(context), fontSize: 14),
                  decoration: InputDecoration(
                    labelText: LanguageService.tr('المبلغ', 'Amount'),
                    helperText: LanguageService.tr(
                        'هيتم خصمه من الخزنة', 'Will be deducted from cash'),
                    prefixIcon: const Icon(Icons.attach_money_rounded,
                        color: AppColors.success, size: 20),
                  ),
                  onChanged: (v) => setSt(() {}),
                ),
                if (amount > 0) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.success.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: AppColors.success.withOpacity(0.4)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          LanguageService.tr(
                              'الرصيد بعد الشحن', 'New Balance'),
                          style: const TextStyle(
                            color: AppColors.success,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          fmt.format(machine.balance + amount),
                          style: const TextStyle(
                            color: AppColors.success,
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: Text(LanguageService.tr('إلغاء', 'Cancel')),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success),
                onPressed: () async {
                  if (amount <= 0) return;
                  final err =
                      await DbService.rechargeMachine(machine.id, amount);
                  if (err != null) {
                    if (c.mounted) {
                      ScaffoldMessenger.of(c).showSnackBar(SnackBar(
                        content: Text(err),
                        backgroundColor: AppColors.error,
                      ));
                    }
                    return;
                  }
                  done = true;
                  onDone();
                  if (c.mounted) Navigator.pop(c);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(LanguageService.tr(
                          'تم الشحن بنجاح', 'Recharged successfully')),
                      backgroundColor: AppColors.success,
                      behavior: SnackBarBehavior.floating,
                      margin: const EdgeInsets.all(16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ));
                  }
                },
                icon: const Icon(Icons.check_rounded, size: 18),
                label: Text(LanguageService.tr('شحن', 'Recharge')),
              ),
            ],
          );
        },
      ),
    );
    return done;
  }
}
