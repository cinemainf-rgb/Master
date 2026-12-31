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
  static Future<void> show(
      BuildContext context, Wallet w, VoidCallback onDone) async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: ThemeService.bg(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (c) {
        return ValueListenableBuilder<bool>(
          valueListenable: PrivacyService.hide,
          builder: (context, hide, _) {
            var all = Hive.box('transactions')
                .values
                .map((e) => Transaction.fromMap(e))
                .toList();
            var ops = all
                .where((t) =>
                    t.referenceId == w.id && t.method == 'WALLET')
                .toList()
                .reversed
                .toList();
            final fmt = NumberFormat.currency(
              symbol: LanguageService.tr('ج', 'EGP'),
              decimalDigits: 0,
              locale: 'en_US',
            );

            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: ThemeService.border(context),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(Icons.receipt_long_rounded,
                          color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text(
                        '${LanguageService.tr('سجل حركات:', 'History:')} ${w.name}',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: ThemeService.text(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ops.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 64,
                                  color: ThemeService.textMuted(context)
                                      .withOpacity(0.5),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  LanguageService.tr('لا يوجد حركات مسجلة',
                                      'No transactions'),
                                  style: TextStyle(
                                    color: ThemeService.textMuted(context),
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: ops.length,
                            itemBuilder: (context, i) {
                              final op = ops[i];
                              final isIn = op.type == 'WALLET_IN';
                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: ThemeService.surface(context),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                      color: ThemeService.border(context)),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: (isIn
                                                ? AppColors.success
                                                : AppColors.error)
                                            .withOpacity(0.14),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        isIn
                                            ? Icons.arrow_downward_rounded
                                            : Icons.arrow_upward_rounded,
                                        color: isIn
                                            ? AppColors.success
                                            : AppColors.error,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            isIn
                                                ? LanguageService.tr(
                                                    'وارد', 'In')
                                                : LanguageService.tr(
                                                    'صادر', 'Out'),
                                            style: TextStyle(
                                              color: isIn
                                                  ? AppColors.success
                                                  : AppColors.error,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13,
                                            ),
                                          ),
                                          Text(
                                            op.date,
                                            style: TextStyle(
                                              color: ThemeService.textMuted(
                                                  context),
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          hide ? '****' : fmt.format(op.amount),
                                          style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            color: ThemeService.text(context),
                                            fontSize: 13.5,
                                          ),
                                        ),
                                        Text(
                                          '${LanguageService.tr('عمولة:', 'Fee:')} ${hide ? '****' : fmt.format(op.profit)}',
                                          style: TextStyle(
                                            color: ThemeService.textMuted(
                                                context),
                                            fontSize: 10.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit_rounded,
                                          color: AppColors.info, size: 18),
                                      onPressed: () async {
                                        if (await PinGuard.verify(context)) {
                                          _editDialog(
                                              c, w, op, isIn, onDone);
                                        }
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_rounded,
                                          color: AppColors.error, size: 18),
                                      onPressed: () async {
                                        if (!await PinGuard.verify(context)) {
                                          return;
                                        }
                                        if (!context.mounted) return;
                                        bool confirm = await showDialog(
                                              context: context,
                                              builder: (ctx) => AlertDialog(
                                                backgroundColor:
                                                    ThemeService.surface(ctx),
                                                shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            20)),
                                                title: Text(LanguageService.tr(
                                                    'حذف العملية؟',
                                                    'Delete transaction?')),
                                                content: Text(LanguageService.tr(
                                                    'هيتم إرجاع الأرصدة لحالتها قبل العملية',
                                                    'Balances will be reverted')),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                            ctx, false),
                                                    child: Text(LanguageService
                                                        .tr('إلغاء', 'Cancel')),
                                                  ),
                                                  TextButton(
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                            ctx, true),
                                                    child: Text(
                                                      LanguageService.tr(
                                                          'حذف', 'Delete'),
                                                      style: const TextStyle(
                                                          color:
                                                              AppColors.error),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ) ??
                                            false;
                                        if (confirm) {
                                          await DbService.deleteWalletOp(
                                            op.id,
                                            op.referenceId ?? w.id,
                                            isIn,
                                            op.amount,
                                            op.profit,
                                          );
                                          onDone();
                                          if (c.mounted) Navigator.pop(c);
                                        }
                                      },
                                    ),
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

  static void _editDialog(BuildContext parentContext, Wallet w, Transaction op,
      bool isIn, VoidCallback onDone) {
    final amtCtrl = TextEditingController(text: op.amount.toString());
    final feeCtrl = TextEditingController(text: op.profit.toString());
    showDialog(
      context: parentContext,
      builder: (c) => AlertDialog(
        backgroundColor: ThemeService.surface(c),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          LanguageService.tr('تعديل العملية', 'Edit Transaction'),
          style: TextStyle(
            color: ThemeService.text(c),
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amtCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                  labelText:
                      LanguageService.tr('المبلغ الجديد', 'New Amount')),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: feeCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                  labelText:
                      LanguageService.tr('العمولة الجديدة', 'New Fee')),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(LanguageService.tr('إلغاء', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              double newAmt = double.tryParse(amtCtrl.text) ?? 0;
              double newFee = double.tryParse(feeCtrl.text) ?? 0;
              String? err = await DbService.updateWalletOp(
                op.id,
                w.id,
                isIn,
                op.amount,
                op.profit,
                newAmt,
                newFee,
              );
              if (err != null) {
                if (c.mounted) {
                  ScaffoldMessenger.of(c).showSnackBar(SnackBar(
                    content: Text(err),
                    backgroundColor: AppColors.error,
                  ));
                }
              } else {
                onDone();
                if (c.mounted) Navigator.pop(c);
                if (parentContext.mounted) Navigator.pop(parentContext);
              }
            },
            child: Text(LanguageService.tr('حفظ التعديل', 'Save')),
          ),
        ],
      ),
    );
  }
}
