import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/battery_optimization_service.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/sms_inbox_reader.dart';
import '../../data/models/wallet.dart';
import '../../widgets/pin_guard.dart';
import 'wallet_dialogs.dart';
import 'wallet_history_sheet.dart';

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
    final fmt = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0, locale: 'en_US');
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
                    WalletDialogs.transaction(context, wallet, true, _loadData);
                  }),
                  _buildBottomSheetAction(Icons.arrow_upward, LanguageService.tr('صادر', 'Out'), Colors.redAccent, () {
                    Navigator.pop(c);
                    WalletDialogs.transaction(context, wallet, false, _loadData);
                  }),
                  _buildBottomSheetAction(Icons.swap_horiz, LanguageService.tr('تحويل', 'Transfer'), Colors.blue, () {
                    Navigator.pop(c);
                    WalletDialogs.transfer(context, wallet, _wallets, _loadData);
                  }),
                  _buildBottomSheetAction(Icons.receipt_long, LanguageService.tr('كشف حساب', 'History'), Colors.orange, () {
                    Navigator.pop(c);
                    WalletHistorySheet.show(context, wallet, _loadData);
                  }),
                  _buildBottomSheetAction(Icons.edit, LanguageService.tr('تعديل', 'Edit'), Colors.blueGrey, () async {
                    Navigator.pop(c);
                    if (await PinGuard.verify(context)) WalletDialogs.edit(context, wallet, _loadData);
                  }),
                  _buildBottomSheetAction(Icons.delete, LanguageService.tr('حذف', 'Delete'), AppColors.error, () async {
                    Navigator.pop(c);
                    if (await PinGuard.verify(context)) WalletDialogs.delete(context, wallet, _loadData);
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

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0, locale: 'en_US');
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
