import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../data/models/wallet.dart';
import '../../data/models/transaction.dart';

class WalletsScreen extends StatefulWidget {
  const WalletsScreen({super.key});
  @override
  State<WalletsScreen> createState() => _WalletsScreenState();
}

class _WalletsScreenState extends State<WalletsScreen> {
  List<Wallet> _wallets = [];

  @override
  void initState() { super.initState(); _loadData(); }

  void _loadData() => setState(() => _wallets = DbService.getWallets());

  void _addWallet() {
    final nameCtrl = TextEditingController();
    final limitCtrl = TextEditingController(text: '200000');
    final balCtrl = TextEditingController();

    showDialog(context: context, builder: (c) => AlertDialog(
      backgroundColor: Colors.white,
      title: const Text('محفظة جديدة'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم المحفظة')),
        TextField(controller: balCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الرصيد')),
        TextField(controller: limitCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الليمت الشهري')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
        ElevatedButton(onPressed: () async {
          if (nameCtrl.text.isEmpty) return;
          await DbService.saveWallet(Wallet(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            name: nameCtrl.text, balance: double.tryParse(balCtrl.text) ?? 0,
            limit: double.tryParse(limitCtrl.text) ?? 200000, usedLimit: 0,
            monthKey: DbService.getCurrentMonthKey(),
          ));
          _loadData(); if (c.mounted) Navigator.pop(c);
        }, child: const Text('حفظ')),
      ],
    ));
  }

  void _transaction(Wallet w, bool isIn) {
    final amtCtrl = TextEditingController();
    final feeCtrl = TextEditingController(text: '0');

    showDialog(context: context, builder: (c) => AlertDialog(
      backgroundColor: Colors.white,
      title: Text(isIn ? 'وارد (تحويل لك)' : 'صادر (تحويل منك)', style: TextStyle(color: isIn ? AppColors.success : AppColors.error)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ')),
        TextField(controller: feeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'العمولة')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
        ElevatedButton(onPressed: () async {
          double amt = double.tryParse(amtCtrl.text) ?? 0;
          double fee = double.tryParse(feeCtrl.text) ?? 0;
          String? err = await DbService.processWalletOp(w, isIn, amt, fee);
          if (err != null) {
            if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(err), backgroundColor: AppColors.error));
          } else {
            _loadData(); if (c.mounted) Navigator.pop(c);
          }
        }, child: const Text('تأكيد')),
      ],
    ));
  }

  // 🌟 تعديل حركة من السجل
  void _editWalletOp(Transaction op, Wallet w, void Function() refreshSheet) {
    final amtCtrl = TextEditingController(text: op.amount.toStringAsFixed(0));
    final feeCtrl = TextEditingController(text: op.profit.toStringAsFixed(0));
    bool isIn = op.type == 'WALLET_IN';

    showDialog(context: context, builder: (c) => StatefulBuilder(
      builder: (c, setStateDialog) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('تعديل الحركة'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(child: ChoiceChip(
              label: const Text('وارد'), selected: isIn,
              onSelected: (_) => setStateDialog(() => isIn = true),
            )),
            const SizedBox(width: 8),
            Expanded(child: ChoiceChip(
              label: const Text('صادر'), selected: !isIn,
              onSelected: (_) => setStateDialog(() => isIn = false),
            )),
          ]),
          const SizedBox(height: 12),
          TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ')),
          TextField(controller: feeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'العمولة')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
          ElevatedButton(onPressed: () async {
            double newAmt = double.tryParse(amtCtrl.text) ?? 0;
            double newFee = double.tryParse(feeCtrl.text) ?? 0;
            bool oldIsIn = op.type == 'WALLET_IN';
            String? err = await DbService.editWalletOp(
              op.id, op.referenceId ?? w.id,
              oldIsIn, op.amount, op.profit,
              isIn, newAmt, newFee,
            );
            if (err != null) {
              if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(err), backgroundColor: AppColors.error));
            } else {
              _loadData();
              refreshSheet();
              if (c.mounted) Navigator.pop(c);
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تعديل الحركة')));
            }
          }, child: const Text('حفظ التعديل')),
        ],
      ),
    ));
  }

  // 🌟 سجل حركات المحفظة - حذف + تعديل
  void _showHistory(Wallet w) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) {
        return StatefulBuilder(
          builder: (context, setStateSheet) {
            var all = Hive.box(DbService.transactionsBox).values.map((e) => Transaction.fromMap(e)).toList();
            var ops = all.where((t) => t.referenceId == w.id && t.method == 'WALLET').toList().reversed.toList();
            final fmt = NumberFormat.currency(symbol: 'ج', decimalDigits: 0);

            return Container(
              height: MediaQuery.of(context).size.height * 0.7,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('سجل حركات: ${w.name}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary))),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(c)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ops.isEmpty
                      ? const Center(child: Text('لا يوجد حركات مسجلة', style: TextStyle(color: AppColors.textLight)))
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
                                        Text(isIn ? 'وارد' : 'صادر', style: TextStyle(color: isIn ? AppColors.success : AppColors.error, fontWeight: FontWeight.bold)),
                                        Text(op.date, style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(fmt.format(op.amount), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                                      Text('عمولة: ${fmt.format(op.profit)}', style: const TextStyle(color: AppColors.textLight, fontSize: 11)),
                                    ],
                                  ),
                                  // 🌟 زرار التعديل
                                  IconButton(
                                    icon: const Icon(Icons.edit, color: AppColors.primary, size: 20),
                                    onPressed: () => _editWalletOp(op, w, () => setStateSheet(() {})),
                                  ),
                                  // 🌟 زرار الحذف
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: AppColors.error, size: 20),
                                    onPressed: () async {
                                      bool confirm = await showDialog(context: context, builder: (ctx) => AlertDialog(
                                        title: const Text('حذف العملية؟'),
                                        content: const Text('هيتم إرجاع الأرصدة لحالتها قبل العملية. هل أنت متأكد؟'),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
                                          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف', style: TextStyle(color: AppColors.error))),
                                        ]
                                      )) ?? false;

                                      if (confirm) {
                                        await DbService.deleteWalletOp(op.id, op.referenceId ?? w.id, isIn, op.amount, op.profit);
                                        _loadData();
                                        setStateSheet(() {});
                                        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم مسح الحركة وعكس الفلوس')));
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
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(symbol: 'ج', decimalDigits: 0);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('المحافظ')),
      floatingActionButton: FloatingActionButton(backgroundColor: AppColors.primary, onPressed: _addWallet, child: const Icon(Icons.add, color: Colors.white)),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _wallets.length,
        itemBuilder: (c, i) {
          final w = _wallets[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
            child: Column(children: [
              Row(children: [
                CircleAvatar(backgroundColor: AppColors.background, child: const Icon(Icons.account_balance_wallet, color: AppColors.primary)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(w.name, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 16)),
                  Text('الليمت المتبقي: ${fmt.format(w.remainingLimit)}', style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
                ])),
                Text(fmt.format(w.balance), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 18)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AppColors.success), onPressed: () => _transaction(w, true), child: const Text('وارد', style: TextStyle(color: Colors.white)))),
                const SizedBox(width: 8),
                Expanded(child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AppColors.error), onPressed: () => _transaction(w, false), child: const Text('صادر', style: TextStyle(color: Colors.white)))),
              ]),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.primary)),
                  onPressed: () => _showHistory(w),
                  icon: const Icon(Icons.history, color: AppColors.primary, size: 18),
                  label: const Text('سجل الحركات', style: TextStyle(color: AppColors.primary)),
                ),
              )
            ]),
          );
        },
      ),
    );
  }
}
