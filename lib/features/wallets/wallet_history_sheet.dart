import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/privacy_service.dart';
import '../../core/services/theme_service.dart';
import '../../data/models/transaction.dart';
import '../../data/models/wallet.dart';
import '../../widgets/pin_guard.dart';

class WalletHistorySheet {
  static Future<void> show(BuildContext context, Wallet w, VoidCallback onDone) async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: ThemeService.bg(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) {
        return ValueListenableBuilder<bool>(
          valueListenable: PrivacyService.hide,
          builder: (context, hide, _) {
            var all = Hive.box('transactions').values.map((e) => Transaction.fromMap(e)).toList();
            var ops = all.where((t) => t.referenceId == w.id && t.method == 'WALLET').toList().reversed.toList();
            final fmt = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0, locale: 'en_US');

            return Container(
              height: MediaQuery.of(context).size.height * 0.7,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${LanguageService.tr('سجل حركات:', 'History:')} ${w.name}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: ThemeService.text(context))),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ops.isEmpty
                      ? Center(child: Text(LanguageService.tr('لا يوجد حركات مسجلة', 'No transactions'), style: TextStyle(color: ThemeService.textLight(context))))
                      : ListView.builder(
                          itemCount: ops.length,
                          itemBuilder: (context, i) {
                            final op = ops[i];
                            bool isIn = op.type == 'WALLET_IN';
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: ThemeService.card(context), borderRadius: BorderRadius.circular(12), border: Border.all(color: ThemeService.border(context))),
                              child: Row(
                                children: [
                                  Icon(isIn ? Icons.arrow_downward : Icons.arrow_upward, color: isIn ? AppColors.success : AppColors.error),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(isIn ? LanguageService.tr('وارد', 'In') : LanguageService.tr('صادر', 'Out'), style: TextStyle(color: isIn ? AppColors.success : AppColors.error, fontWeight: FontWeight.bold)),
                                        Text(op.date, style: TextStyle(color: ThemeService.textLight(context), fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(hide ? '****' : fmt.format(op.amount), style: TextStyle(fontWeight: FontWeight.bold, color: ThemeService.text(context))),
                                      Text('${LanguageService.tr('عمولة:', 'Fee:')} ${hide ? '****' : fmt.format(op.profit)}', style: TextStyle(color: ThemeService.textLight(context), fontSize: 11)),
                                    ],
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                                    onPressed: () async {
                                      if (await PinGuard.verify(context)) {
                                        _editDialog(c, w, op, isIn, onDone);
                                      }
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: AppColors.error, size: 20),
                                    onPressed: () async {
                                      if (!await PinGuard.verify(context)) return;
                                      if (!context.mounted) return;
                                      bool confirm = await showDialog(context: context, builder: (ctx) => AlertDialog(
                                        title: Text(LanguageService.tr('حذف العملية؟', 'Delete transaction?')),
                                        content: Text(LanguageService.tr('هيتم إرجاع الأرصدة لحالتها قبل العملية. هل أنت متأكد؟', 'Balances will be reverted. Are you sure?')),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(LanguageService.tr('إلغاء', 'Cancel'))),
                                          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(LanguageService.tr('حذف', 'Delete'), style: const TextStyle(color: AppColors.error))),
                                        ],
                                      )) ?? false;
                                      if (confirm) {
                                        await DbService.deleteWalletOp(op.id, op.referenceId ?? w.id, isIn, op.amount, op.profit);
                                        onDone();
                                        if (c.mounted) Navigator.pop(c);
                                      }
                                    },
                                  )
                                ],
                              ),
                            );
                          },
                        ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  static void _editDialog(BuildContext parentContext, Wallet w, Transaction op, bool isIn, VoidCallback onDone) {
    final amtCtrl = TextEditingController(text: op.amount.toString());
    final feeCtrl = TextEditingController(text: op.profit.toString());
    showDialog(context: parentContext, builder: (c) => AlertDialog(
      backgroundColor: ThemeService.card(c),
      title: Text(LanguageService.tr('تعديل العملية', 'Edit Transaction'), style: TextStyle(color: ThemeService.text(c))),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: LanguageService.tr('المبلغ الجديد', 'New Amount'))),
        TextField(controller: feeCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: LanguageService.tr('العمولة الجديدة', 'New Fee'))),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(LanguageService.tr('إلغاء', 'Cancel'))),
        ElevatedButton(onPressed: () async {
          double newAmt = double.tryParse(amtCtrl.text) ?? 0;
          double newFee = double.tryParse(feeCtrl.text) ?? 0;
          String? err = await DbService.updateWalletOp(op.id, w.id, isIn, op.amount, op.profit, newAmt, newFee);
          if (err != null) {
            if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(err), backgroundColor: AppColors.error));
          } else {
            onDone();
            if (c.mounted) Navigator.pop(c);
            if (parentContext.mounted) Navigator.pop(parentContext);
          }
        }, child: Text(LanguageService.tr('حفظ التعديل', 'Save'))),
      ],
    ));
  }
}
