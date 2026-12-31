import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/theme_service.dart';
import '../../data/models/wallet.dart';

class WalletDialogs {
  static Future<void> transaction(
      BuildContext context, Wallet w, bool isIn, VoidCallback onDone) async {
    final amtCtrl = TextEditingController();
    final feeCtrl = TextEditingController(text: '0');
    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: ThemeService.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isIn
              ? LanguageService.tr('وارد (تحويل لك)', 'In (Transfer to you)')
              : LanguageService.tr(
                  'صادر (تحويل منك)', 'Out (Transfer from you)'),
          style: TextStyle(
            color: isIn ? AppColors.success : AppColors.error,
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amtCtrl,
              keyboardType: TextInputType.number,
              decoration:
                  InputDecoration(labelText: LanguageService.tr('المبلغ', 'Amount')),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: feeCtrl,
              keyboardType: TextInputType.number,
              decoration:
                  InputDecoration(labelText: LanguageService.tr('العمولة', 'Fee')),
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
              double amt = double.tryParse(amtCtrl.text) ?? 0;
              double fee = double.tryParse(feeCtrl.text) ?? 0;
              String? err = await DbService.processWalletOp(w, isIn, amt, fee);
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
              }
            },
            child: Text(LanguageService.tr('تأكيد', 'Confirm')),
          ),
        ],
      ),
    );
  }

  static Future<void> transfer(
    BuildContext context,
    Wallet fromWallet,
    List<Wallet> allWallets,
    VoidCallback onDone,
  ) async {
    Wallet? toWallet;
    final amtCtrl = TextEditingController();
    final feeCtrl = TextEditingController(text: '0');
    final otherWallets =
        allWallets.where((w) => w.id != fromWallet.id).toList();

    if (otherWallets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(LanguageService.tr(
            'مفيش محافظ تانية للتحويل', 'No other wallets to transfer')),
        backgroundColor: AppColors.warning,
      ));
      return;
    }

    await showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (context, setSt) => AlertDialog(
          backgroundColor: ThemeService.surface(context),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            '${LanguageService.tr('تحويل من', 'Transfer from')} ${fromWallet.name}',
            style: TextStyle(
              color: ThemeService.text(context),
              fontWeight: FontWeight.w800,
              fontSize: 17,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<Wallet>(
                value: toWallet,
                decoration: InputDecoration(
                  labelText: LanguageService.tr('إلى محفظة', 'To Wallet'),
                ),
                items: otherWallets
                    .map((w) => DropdownMenuItem(value: w, child: Text(w.name)))
                    .toList(),
                onChanged: (v) => setSt(() => toWallet = v),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amtCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                    labelText: LanguageService.tr('المبلغ', 'Amount')),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: feeCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                    labelText: LanguageService.tr('العمولة', 'Fee')),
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
                if (toWallet == null) return;
                double amt = double.tryParse(amtCtrl.text) ?? 0;
                double fee = double.tryParse(feeCtrl.text) ?? 0;
                String? err1 =
                    await DbService.processWalletOp(fromWallet, false, amt, fee);
                if (err1 != null) {
                  if (c.mounted) {
                    ScaffoldMessenger.of(c).showSnackBar(SnackBar(
                      content: Text(err1),
                      backgroundColor: AppColors.error,
                    ));
                  }
                  return;
                }
                await DbService.processWalletOp(toWallet!, true, amt, 0);
                onDone();
                if (c.mounted) Navigator.pop(c);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(LanguageService.tr(
                        'تم التحويل بنجاح', 'Transfer completed')),
                    backgroundColor: AppColors.success,
                  ));
                }
              },
              child: Text(LanguageService.tr('تأكيد', 'Confirm')),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> edit(
      BuildContext context, Wallet wallet, VoidCallback onDone) async {
    final nameCtrl = TextEditingController(text: wallet.name);
    final limitCtrl = TextEditingController(text: wallet.limit.toInt().toString());
    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: ThemeService.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          LanguageService.tr('تعديل المحفظة', 'Edit Wallet'),
          style: TextStyle(
            color: ThemeService.text(context),
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                  labelText:
                      LanguageService.tr('اسم المحفظة', 'Wallet Name')),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: limitCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                  labelText:
                      LanguageService.tr('الليمت الشهري', 'Monthly Limit')),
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
              wallet.name = nameCtrl.text;
              wallet.limit =
                  double.tryParse(limitCtrl.text) ?? wallet.limit;
              await DbService.saveWallet(wallet);
              onDone();
              if (c.mounted) Navigator.pop(c);
            },
            child: Text(LanguageService.tr('حفظ', 'Save')),
          ),
        ],
      ),
    );
  }

  static Future<void> delete(
      BuildContext context, Wallet wallet, VoidCallback onDone) async {
    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: ThemeService.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          LanguageService.tr('حذف المحفظة؟', 'Delete wallet?'),
          style: const TextStyle(
            color: AppColors.error,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(LanguageService.tr(
          'هيتم حذف المحفظة نهائياً. هل أنت متأكد؟',
          'This wallet will be permanently deleted. Are you sure?',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(LanguageService.tr('إلغاء', 'Cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              await DbService.deleteWallet(wallet.id);
              onDone();
              if (c.mounted) Navigator.pop(c);
            },
            child: Text(LanguageService.tr('حذف', 'Delete')),
          ),
        ],
      ),
    );
  }
}
