import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/battery_optimization_service.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/sms_inbox_reader.dart';
import '../../data/models/wallet.dart';
import '../../data/models/transaction.dart';
import '../../widgets/pin_guard.dart';

class WalletsScreen extends StatefulWidget {
  const WalletsScreen({super.key});
  @override
  State<WalletsScreen> createState() => _WalletsScreenState();
}

class _WalletsScreenState extends State<WalletsScreen> {
  List<Wallet> _wallets = [];
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() => setState(() => _wallets = DbService.getWallets());

  void _addWallet() {
    final nameCtrl = TextEditingController();
    final limitCtrl = TextEditingController(text: '200000');
    final balCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(LanguageService.tr('محفظة جديدة', 'New Wallet'), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: InputDecoration(labelText: LanguageService.tr('اسم المحفظة', 'Wallet Name'))),
              const SizedBox(height: 12),
              TextField(controller: balCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: LanguageService.tr('الرصيد الافتتاحي', 'Opening Balance'))),
              const SizedBox(height: 12),
              TextField(controller: limitCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: LanguageService.tr('الليمت الشهري', 'Monthly Limit'))),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(LanguageService.tr('إلغاء', 'Cancel'), style: const TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              if (nameCtrl.text.isEmpty) return;
              await DbService.saveWallet(Wallet(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                name: nameCtrl.text,
                balance: double.tryParse(balCtrl.text) ?? 0,
                limit: double.tryParse(limitCtrl.text) ?? 200000,
                usedLimit: 0,
                monthKey: DbService.getCurrentMonthKey(),
              ));
              _loadData();
              if (c.mounted) Navigator.pop(c);
            },
            child: Text(LanguageService.tr('حفظ', 'Save'), style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _syncSms() async {
    if (_syncing) return;
    setState(() => _syncing = true);

    await BatteryOptimizationService.requestIgnoreBatteryOptimizations();

    final res = await SmsInboxReader.syncLatest();
    _loadData();

    if (!mounted) return;
    setState(() => _syncing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res),
        backgroundColor: res.startsWith('تم') ? AppColors.success : AppColors.warning,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _onReorder(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex--;
    final item = _wallets.removeAt(oldIndex);
    _wallets.insert(newIndex, item);
    setState(() {});
    await DbService.saveWalletsOrder(_wallets.map((w) => w.id).toList());
  }

  void _showWalletOptions(Wallet wallet) {
    final fmt = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(wallet.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.primary)),
                  Text(fmt.format(wallet.balance), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.primary)),
                ],
              ),
              const SizedBox(height: 8),
              Text('${LanguageService.tr('الليمت المتبقي:', 'Remaining limit:')} ${fmt.format(wallet.remainingLimit)}', style: const TextStyle(color: AppColors.textLight, fontSize: 14)),
              const Divider(height: 30, color: Colors.black12),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 3,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.1,
                children: [
                  _buildBottomSheetAction(Icons.arrow_downward, LanguageService.tr('وارد', 'In'), Colors.green, () {
                    Navigator.pop(c);
                    _transactionDialog(wallet, true);
                  }),
                  _buildBottomSheetAction(Icons.arrow_upward, LanguageService.tr('صادر', 'Out'), Colors.redAccent, () {
                    Navigator.pop(c);
                    _transactionDialog(wallet, false);
                  }),
                  _buildBottomSheetAction(Icons.swap_horiz, LanguageService.tr('تحويل', 'Transfer'), Colors.blue, () {
                    Navigator.pop(c);
                    _showTransferDialog(wallet);
                  }),
                  _buildBottomSheetAction(Icons.receipt_long, LanguageService.tr('كشف حساب', 'History'), Colors.orange, () {
                    Navigator.pop(c);
                    _showHistory(wallet);
                  }),
                  _buildBottomSheetAction(Icons.edit, LanguageService.tr('تعديل', 'Edit'), Colors.blueGrey, () async {
                    Navigator.pop(c);
                    if (await PinGuard.verify(context)) _editWalletDialog(wallet);
                  }),
                  _buildBottomSheetAction(Icons.delete, LanguageService.tr('حذف', 'Delete'), AppColors.error, () async {
                    Navigator.pop(c);
                    if (await PinGuard.verify(context)) _deleteWalletDialog(wallet);
                  }),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBottomSheetAction(IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(backgroundColor: color.withOpacity(0.1), child: Icon(icon, color: color, size: 24)),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.primary)),
          ],
        ),
      ),
    );
  }

  void _transactionDialog(Wallet w, bool isIn) {
    final amtCtrl = TextEditingController();
    final feeCtrl = TextEditingController(text: '0');
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          isIn ? LanguageService.tr('وارد (تحويل لك)', 'In (Transfer to you)') : LanguageService.tr('صادر (تحويل منك)', 'Out (Transfer from you)'),
          style: TextStyle(color: isIn ? AppColors.success : AppColors.error),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: LanguageService.tr('المبلغ', 'Amount'))),
            const SizedBox(height: 12),
            TextField(controller: feeCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: LanguageService.tr('العمولة', 'Fee'))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(LanguageService.tr('إلغاء', 'Cancel'), style: const TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              double amt = double.tryParse(amtCtrl.text) ?? 0;
              double fee = double.tryParse(feeCtrl.text) ?? 0;
              String? err = await DbService.processWalletOp(w, isIn, amt, fee);
              if (err != null) {
                if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(err), backgroundColor: AppColors.error));
              } else {
                _loadData();
                if (c.mounted) Navigator.pop(c);
              }
            },
            child: Text(LanguageService.tr('تأكيد', 'Confirm'), style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showTransferDialog(Wallet fromWallet) {
    Wallet? toWallet;
    final amtCtrl = TextEditingController();
    final feeCtrl = TextEditingController(text: '0');
    final otherWallets = _wallets.where((w) => w.id != fromWallet.id).toList();
    if (otherWallets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('مفيش محافظ تانية للتحويل!', 'No other wallets to transfer!'))));
      return;
    }
    showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (context, setSt) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text('${LanguageService.tr('تحويل من', 'Transfer from')} ${fromWallet.name}', style: const TextStyle(color: AppColors.primary, fontSize: 18)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<Wallet>(
                  value: toWallet,
                  decoration: InputDecoration(labelText: LanguageService.tr('إلى محفظة', 'To Wallet')),
                  items: otherWallets.map((w) => DropdownMenuItem(value: w, child: Text(w.name))).toList(),
                  onChanged: (v) => setSt(() => toWallet = v),
                ),
                const SizedBox(height: 12),
                TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: LanguageService.tr('المبلغ', 'Amount'))),
                const SizedBox(height: 12),
                TextField(controller: feeCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: LanguageService.tr('العمولة', 'Fee'))),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c), child: Text(LanguageService.tr('إلغاء', 'Cancel'), style: const TextStyle(color: Colors.grey))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                onPressed: () async {
                  if (toWallet == null) return;
                  double amt = double.tryParse(amtCtrl.text) ?? 0;
                  double fee = double.tryParse(feeCtrl.text) ?? 0;
                  String? err1 = await DbService.processWalletOp(fromWallet, false, amt, fee);
                  if (err1 != null) {
                    if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(err1), backgroundColor: AppColors.error));
                    return;
                  }
                  await DbService.processWalletOp(toWallet!, true, amt, 0);
                  _loadData();
                  if (c.mounted) Navigator.pop(c);
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('تم التحويل بنجاح ✅', 'Transfer completed ✅')), backgroundColor: AppColors.success));
                },
                child: Text(LanguageService.tr('تأكيد', 'Confirm'), style: const TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _editWalletDialog(Wallet wallet) {
    final nameCtrl = TextEditingController(text: wallet.name);
    final limitCtrl = TextEditingController(text: wallet.limit.toInt().toString());
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(LanguageService.tr('تعديل المحفظة', 'Edit Wallet'), style: const TextStyle(color: AppColors.primary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: InputDecoration(labelText: LanguageService.tr('اسم المحفظة', 'Wallet Name'))),
            const SizedBox(height: 12),
            TextField(controller: limitCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: LanguageService.tr('الليمت الشهري', 'Monthly Limit'))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(LanguageService.tr('إلغاء', 'Cancel'), style: const TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              wallet.name = nameCtrl.text;
              wallet.limit = double.tryParse(limitCtrl.text) ?? wallet.limit;
              await DbService.saveWallet(wallet);
              _loadData();
              if (c.mounted) Navigator.pop(c);
            },
            child: Text(LanguageService.tr('حفظ', 'Save'), style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _deleteWalletDialog(Wallet wallet) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(LanguageService.tr('حذف المحفظة؟', 'Delete wallet?'), style: const TextStyle(color: AppColors.error)),
        content: Text(LanguageService.tr('هيتم حذف المحفظة نهائياً. هل أنت متأكد؟', 'This wallet will be permanently deleted. Are you sure?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(LanguageService.tr('إلغاء', 'Cancel'), style: const TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              await DbService.deleteWallet(wallet.id);
              _loadData();
              if (c.mounted) Navigator.pop(c);
            },
            child: Text(LanguageService.tr('حذف', 'Delete'), style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showHistory(Wallet w) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) {
        var all = Hive.box('transactions').values.map((e) => Transaction.fromMap(e)).toList();
        var ops = all.where((t) => t.referenceId == w.id && t.method == 'WALLET').toList().reversed.toList();
        final fmt = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0);
        return Container(
          height: MediaQuery.of(context).size.height * 0.7,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${LanguageService.tr('سجل حركات:', 'History:')} ${w.name}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary)),
              const SizedBox(height: 16),
              Expanded(
                child: ops.isEmpty
                  ? Center(child: Text(LanguageService.tr('لا يوجد حركات مسجلة', 'No transactions'), style: const TextStyle(color: AppColors.textLight)))
                  : ListView.builder(
                      itemCount: ops.length,
                      itemBuilder: (context, i) {
                        final op = ops[i];
                        bool isIn = op.type == 'WALLET_IN';
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.black12)),
                          child: Row(
                            children: [
                              Icon(isIn ? Icons.arrow_downward : Icons.arrow_upward, color: isIn ? AppColors.success : AppColors.error),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(isIn ? LanguageService.tr('وارد', 'In') : LanguageService.tr('صادر', 'Out'), style: TextStyle(color: isIn ? AppColors.success : AppColors.error, fontWeight: FontWeight.bold)),
                                    Text(op.date, style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(fmt.format(op.amount), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                                  Text('${LanguageService.tr('عمولة:', 'Fee:')} ${fmt.format(op.profit)}', style: const TextStyle(color: AppColors.textLight, fontSize: 11)),
                                ],
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                                onPressed: () async {
                                  if (await PinGuard.verify(context)) {
                                    _editTransactionDialog(c, w, op, isIn);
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
                                    ]
                                  )) ?? false;
                                  if (confirm) {
                                    await DbService.deleteWalletOp(op.id, op.referenceId ?? w.id, isIn, op.amount, op.profit);
                                    _loadData();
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
      }
    );
  }

  void _editTransactionDialog(BuildContext parentContext, Wallet w, Transaction op, bool isIn) {
    final amtCtrl = TextEditingController(text: op.amount.toString());
    final feeCtrl = TextEditingController(text: op.profit.toString());
    showDialog(context: context, builder: (c) => AlertDialog(
      backgroundColor: Colors.white,
      title: Text(LanguageService.tr('تعديل العملية', 'Edit Transaction'), style: const TextStyle(color: AppColors.primary)),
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
            _loadData();
            if (c.mounted) Navigator.pop(c);
            if (parentContext.mounted) Navigator.pop(parentContext);
          }
        }, child: Text(LanguageService.tr('حفظ التعديل', 'Save'))),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(LanguageService.tr('المحافظ', 'Wallets')),
        actions: [
          IconButton(
            icon: _syncing
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
                : const Icon(Icons.sync),
            onPressed: _syncing ? null : _syncSms,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(backgroundColor: AppColors.primary, onPressed: _addWallet, child: const Icon(Icons.add, color: Colors.white)),
      body: _wallets.isEmpty
          ? Center(child: Text(LanguageService.tr('لا يوجد محافظ مضافة', 'No wallets added'), style: const TextStyle(color: AppColors.textLight)))
          : ReorderableListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _wallets.length,
              onReorder: _onReorder,
              itemBuilder: (c, i) {
                final w = _wallets[i];
                return InkWell(
                  key: ValueKey(w.id),
                  onTap: () => _showWalletOptions(w),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.black12),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.drag_handle, color: Colors.grey),
                        const SizedBox(width: 8),
                        CircleAvatar(backgroundColor: AppColors.background, radius: 24, child: const Icon(Icons.account_balance_wallet, color: AppColors.primary)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(w.name, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 16)),
                              const SizedBox(height: 4),
                              Text('${LanguageService.tr('الليمت المتبقي:', 'Remaining limit:')} ${fmt.format(w.remainingLimit)}', style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
                            ],
                          ),
                        ),
                        Text(fmt.format(w.balance), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 18)),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
