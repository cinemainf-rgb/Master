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
    String paymentMethod = LanguageService.tr('كاش', 'Cash');
    String? selectedWalletId;
    final wallets = DbService.getWallets();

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
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ═══════ Current balance ═══════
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

                  // ═══════ Amount ═══════
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    style: TextStyle(
                        color: ThemeService.text(context), fontSize: 14),
                    decoration: InputDecoration(
                      labelText: LanguageService.tr('المبلغ', 'Amount'),
                      prefixIcon: const Icon(Icons.attach_money_rounded,
                          color: AppColors.success, size: 20),
                    ),
                    onChanged: (v) => setSt(() {}),
                  ),
                  const SizedBox(height: 12),

                  // ═══════ Payment Method ═══════
                  DropdownButtonFormField<String>(
                    value: paymentMethod,
                    decoration: InputDecoration(
                      labelText: LanguageService.tr(
                          'مصدر الرصيد', 'Source of Funds'),
                      prefixIcon: const Icon(Icons.payment_rounded,
                          color: AppColors.primary, size: 20),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: LanguageService.tr('كاش', 'Cash'),
                        child: Text(LanguageService.tr(
                            '💵 كاش (من الخزنة)', '💵 Cash (from drawer)')),
                      ),
                      DropdownMenuItem(
                        value: LanguageService.tr('محفظة', 'Wallet'),
                        child: Text(LanguageService.tr(
                            '📱 محفظة إلكترونية', '📱 E-Wallet')),
                      ),
                    ],
                    onChanged: (v) => setSt(() => paymentMethod = v!),
                  ),

                  // ═══════ Wallet selector ═══════
                  if (paymentMethod ==
                      LanguageService.tr('محفظة', 'Wallet')) ...[
                    const SizedBox(height: 10),
                    if (wallets.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.error.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: AppColors.error.withOpacity(0.4)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline_rounded,
                                color: AppColors.error, size: 14),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                LanguageService.tr(
                                    'مفيش محافظ مضافة', 'No wallets added'),
                                style: const TextStyle(
                                  color: AppColors.error,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      DropdownButtonFormField<String>(
                        value: selectedWalletId,
                        decoration: InputDecoration(
                          labelText: LanguageService.tr(
                              'اختر المحفظة', 'Select Wallet'),
                          prefixIcon: const Icon(
                              Icons.account_balance_wallet_rounded,
                              color: AppColors.info,
                              size: 20),
                        ),
                        items: wallets
                            .map((w) => DropdownMenuItem(
                                value: w.id,
                                child: Text(
                                    '${w.name} (${fmt.format(w.balance)})')))
                            .toList(),
                        onChanged: (v) =>
                            setSt(() => selectedWalletId = v),
                      ),
                  ],

                  // ═══════ New balance preview ═══════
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
                  if (paymentMethod ==
                          LanguageService.tr('محفظة', 'Wallet') &&
                      selectedWalletId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(LanguageService.tr(
                          'اختر المحفظة!', 'Select wallet!')),
                      backgroundColor: AppColors.error,
                    ));
                    return;
                  }
                  final err = await DbService.rechargeMachine(
                    machine.id,
                    amount,
                    paymentMethod: paymentMethod,
                    walletId: selectedWalletId,
                  );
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
