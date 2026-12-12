import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/sms_wallet_service.dart';
import '../../data/models/wallet.dart';
import '../../data/models/transaction.dart';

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
    Future.delayed(const Duration(milliseconds: 600), _syncSmsAuto);
  }

  void _loadData() => setState(() => _wallets = DbService.getWallets());

  Wallet? _findWalletForSms(ParsedSms sms) {
    if (sms.type == SmsWalletType.【entity-vodafone¦canonical_name=vodafone】) {
      // 1. لو الرسالة فيها رقم المحفظة - وارد - تطابق بالرقم بالظبط
      if (sms.walletPhone != null && sms.walletPhone!.isNotEmpty) {
        for (final w in _wallets) {
          if (w.type == '【entity-vodafone¦canonical_name=vodafone】' && w.phone == sms.walletPhone) return w;
        }
        for (final w in _wallets) {
          if (w.name.contains(sms.walletPhone!)) return w;
        }
      }
      // 2. صادر - مفيهوش رقم - هنحاول بالرصيد
      if (sms.balanceFromSms != null) {
        Wallet? best;
        double bestDiff = 999999999;
        for (final w in _wallets.where((x) => x.type == '【entity-vodafone¦canonical_name=vodafone】')) {
          final diff = (w.balance - sms.balanceFromSms!).abs();
          if (diff < bestDiff) { bestDiff = diff; best = w; }
        }
        if (best != null && bestDiff < (sms.amount + sms.fee + 100)) return best;
      }
      return null;
    } else {
      // انستا - واحدة بس
      final list = _wallets.where((w) => w.type == 'instapay').toList();
      if (list.length == 1) return list.first;
      if (list.isNotEmpty) {
        for (final w in list) {
          if (w.name.contains('انستا')) return w;
        }
        return list.first;
      }
      return null;
    }
  }

  Future<void> _syncSmsAuto() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    final list = await SmsWalletService.fetchNewSms();
    setState(() => _syncing = false);
    if (list.isEmpty || !mounted) return;
    int added = 0;
    for (final sms in list) {
      final wallet = _findWalletForSms(sms);
      if (wallet == null) continue;
      final isIn = sms.direction == SmsDirection.incoming;
      final err = await DbService.processWalletOp(wallet, isIn, sms.amount, sms.fee);
      if (err != null) continue;
      if (sms.balanceFromSms != null) {
        wallet.balance = sms.balanceFromSms!;
        await DbService.saveWallet(wallet);
      }
      await SmsWalletService.markProcessed(sms.operationId);
      added++;
    }
    _loadData();
    if (mounted && added > 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم تسجيل $added عملية من الرسايل لوحدها ✅'), backgroundColor: AppColors.success));
    }
  }

  void _addWallet() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final limitCtrl = TextEditingController(text: '200000');
    final balCtrl = TextEditingController();
    String type = 'vodafone';
    showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (context, setSt) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('محفظة جديدة', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: type,
                  decoration: const InputDecoration(labelText: 'النوع'),
                  items: const [
                    DropdownMenuItem(value: 'vodafone', child: Text('فودافون كاش')),
                    DropdownMenuItem(value: 'instapay', child: Text('انستا باي')),
                  ],
                  onChanged: (v) => setSt(() => type = v ?? 'vodafone'),
                ),
                const SizedBox(height: 12),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم المحفظة')),
                const SizedBox(height: 12),
                if (type == 'vodafone')
                  TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'رقم المحفظة - 01...')),
                if (type == 'vodafone') const SizedBox(height: 12),
                TextField(controller: balCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الرصيد الافتتاحي')),
                const SizedBox(height: 12),
                TextField(controller: limitCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الليمت الشهري')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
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
                  type: type,
                  phone: type == 'vodafone' ? phoneCtrl.text.trim() : '',
                ));
                _loadData();
                if (c.mounted) Navigator.pop(c);
              },
              child: const Text('حفظ', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _showWalletOptions(Wallet wallet) {
    final fmt = NumberFormat.currency(symbol: 'ج', decimalDigits: 0);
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
              Text(wallet.type == 'instapay' ? 'انستا باي' : 'فودافون كاش - ${wallet.phone}', style: const TextStyle(color: AppColors.textLight, fontSize: 14)),
              Text('الليمت المتبقي: ${fmt.format(wallet.remainingLimit)}', style: const TextStyle(color: AppColors.textLight, fontSize: 14)),
              const Divider(height: 30, color: Colors.black12),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 3,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.1,
                children: [
                  _buildAction(Icons.arrow_downward, 'وارد', Colors.green, () { Navigator.pop(c); _transactionDialog(wallet, true); }),
                  _buildAction(Icons.arrow_upward, 'صادر', Colors.redAccent, () { Navigator.pop(c); _transactionDialog(wallet, false); }),
                  _buildAction(Icons.swap_horiz, 'تحويل', Colors.blue, () { Navigator.pop(c); _showTransferDialog(wallet); }),
                  _buildAction(Icons.receipt_long, 'كشف حساب', Colors.orange, () { Navigator.pop(c); _showHistory(wallet); }),
                  _buildAction(Icons.edit, 'تعديل', Colors.blueGrey, () { Navigator.pop(c); _editWalletDialog(wallet); }),
                  _buildAction(Icons.delete, 'حذف', AppColors.error, () { Navigator.pop(c); _deleteWalletDialog(wallet); }),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAction(IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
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
        title: Text(isIn ? 'وارد (تحويل لك)' : 'صادر (تحويل منك)', style: TextStyle(color: isIn ? AppColors.success : AppColors.error)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ')),
          const SizedBox(height: 12),
          TextField(controller: feeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'العمولة')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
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
            child: const Text('تأكيد', style: TextStyle(color: Colors.white)),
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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('مفيش محافظ تانية للتحويل!')));
      return;
    }
    showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (context, setSt) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('تحويل من ${fromWallet.name}', style: const TextStyle(color: AppColors.primary, fontSize: 18)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<Wallet>(
              value: toWallet,
              decoration: const InputDecoration(labelText: 'إلى محفظة'),
              items: otherWallets.map((w) => DropdownMenuItem(value: w, child: Text(w.name))).toList(),
              onChanged: (v) => setSt(() => toWallet = v),
            ),
            const SizedBox(height: 12),
            TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ')),
            const SizedBox(height: 12),
            TextField(controller: feeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'العمولة')),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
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
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم التحويل بنجاح ✅'), backgroundColor: AppColors.success));
              },
              child: const Text('تأكيد', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _editWalletDialog(Wallet wallet) {
    final nameCtrl = TextEditingController(text: wallet.name);
    final phoneCtrl = TextEditingController(text: wallet.phone);
    final limitCtrl = TextEditingController(text: wallet.limit.toInt().toString());
    String type = wallet.type;
    showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (context, setSt) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('تعديل المحفظة', style: TextStyle(color: AppColors.primary)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              value: type,
              decoration: const InputDecoration(labelText: 'النوع'),
              items: const [DropdownMenuItem(value: 'vodafone', child: Text('فودافون كاش')), DropdownMenuItem(value: 'instapay', child: Text('انستا باي'))],
              onChanged: (v) => setSt(() => type = v ?? 'vodafone'),
            ),
            const SizedBox(height: 12),
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم المحفظة')),
            const SizedBox(height: 12),
            if (type == 'vodafone') TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'رقم المحفظة')),
            if (type == 'vodafone') const SizedBox(height: 12),
            TextField(controller: limitCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الليمت الشهري')),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: () async {
                wallet.name = nameCtrl.text;
                wallet.type = type;
                wallet.phone = type == 'vodafone' ? phoneCtrl.text.trim() : '';
                wallet.limit = double.tryParse(limitCtrl.text) ?? wallet.limit;
                await DbService.saveWallet(wallet);
                _loadData();
                if (c.mounted) Navigator.pop(c);
              },
              child: const Text('حفظ', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _deleteWalletDialog(Wallet wallet) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('حذف المحفظة؟', style: TextStyle(color: AppColors.error)),
        content: Text('هيتم حذف ${wallet.name} نهائياً. هل أنت متأكد؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              await DbService.deleteWallet(wallet.id);
              _loadData();
              if (c.mounted) Navigator.pop(c);
            },
            child: const Text('حذف', style: TextStyle(color: Colors.white)),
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
        final fmt = NumberFormat.currency(symbol: 'ج', decimalDigits: 0);
        return Container(
          height: MediaQuery.of(context).size.height * 0.7,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('سجل حركات: ${w.name}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary)),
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

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(symbol: 'ج', decimalDigits: 0);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('المحافظ'),
        actions: [
          IconButton(onPressed: _syncSmsAuto, icon: _syncing ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.sms_outlined), tooltip: 'مزامنة الرسايل'),
        ],
      ),
      floatingActionButton: FloatingActionButton(backgroundColor: AppColors.primary, onPressed: _addWallet, child: const Icon(Icons.add, color: Colors.white)),
      body: _wallets.isEmpty
          ? const Center(child: Text('لا يوجد محافظ مضافة', style: TextStyle(color: AppColors.textLight)))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _wallets.length,
              itemBuilder: (c, i) {
                final w = _wallets[i];
                return InkWell(
                  onTap: () => _showWalletOptions(w),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
                    child: Row(
                      children: [
                        CircleAvatar(backgroundColor: AppColors.background, radius: 24, child: const Icon(Icons.account_balance_wallet, color: AppColors.primary)),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(w.name, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 16)),
                              const SizedBox(height: 4),
                              Text(w.type == 'instapay' ? 'انستا باي' : 'فودافون - ${w.phone}', style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
                              Text('الليمت المتبقي: ${fmt.format(w.remainingLimit)}', style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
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
