import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/battery_optimization_service.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/privacy_service.dart';
import '../../core/services/sms_inbox_reader.dart';
import '../../core/services/theme_service.dart';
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
        backgroundColor: ThemeService.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          LanguageService.tr('محفظة جديدة', 'New Wallet'),
          style: TextStyle(
            color: ThemeService.text(context),
            fontWeight: FontWeight.w800,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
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
                controller: balCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                    labelText: LanguageService.tr(
                        'الرصيد الافتتاحي', 'Opening Balance')),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: limitCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                    labelText: LanguageService.tr(
                        'الليمت الشهري', 'Monthly Limit')),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(LanguageService.tr('إلغاء', 'Cancel')),
          ),
          ElevatedButton(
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
            child: Text(LanguageService.tr('حفظ', 'Save')),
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(res),
      backgroundColor: res.startsWith('تم') ? AppColors.success : AppColors.warning,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      duration: const Duration(seconds: 4),
    ));
  }

  Future<void> _onReorder(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex--;
    final item = _wallets.removeAt(oldIndex);
    _wallets.insert(newIndex, item);
    setState(() {});
    await DbService.saveWalletsOrder(_wallets.map((w) => w.id).toList());
  }

  void _showWalletOptions(Wallet wallet) {
    final fmt = NumberFormat.currency(
      symbol: LanguageService.tr('ج', 'EGP'),
      decimalDigits: 0,
      locale: 'en_US',
    );
    showModalBottomSheet(
      context: context,
      backgroundColor: ThemeService.bg(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (c) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: ThemeService.border(context),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    wallet.name,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: ThemeService.text(context),
                    ),
                  ),
                  Text(
                    PrivacyService.hide.value
                        ? '****'
                        : fmt.format(wallet.balance),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${LanguageService.tr('الليمت المتبقي:', 'Remaining limit:')} ${PrivacyService.hide.value ? '****' : fmt.format(wallet.remainingLimit)}',
                style: TextStyle(
                  color: ThemeService.textMuted(context),
                  fontSize: 13,
                ),
              ),
              Divider(height: 30, color: ThemeService.border(context)),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.0,
                children: [
                  _action(Icons.arrow_downward_rounded,
                      LanguageService.tr('وارد', 'In'), AppColors.success, () {
                    Navigator.pop(c);
                    WalletDialogs.transaction(context, wallet, true, _loadData);
                  }),
                  _action(Icons.arrow_upward_rounded,
                      LanguageService.tr('صادر', 'Out'), AppColors.error, () {
                    Navigator.pop(c);
                    WalletDialogs.transaction(
                        context, wallet, false, _loadData);
                  }),
                  _action(Icons.swap_horiz_rounded,
                      LanguageService.tr('تحويل', 'Transfer'), AppColors.info,
                      () {
                    Navigator.pop(c);
                    WalletDialogs.transfer(
                        context, wallet, _wallets, _loadData);
                  }),
                  _action(Icons.receipt_long_rounded,
                      LanguageService.tr('كشف حساب', 'History'),
                      AppColors.warning, () {
                    Navigator.pop(c);
                    WalletHistorySheet.show(context, wallet, _loadData);
                  }),
                  _action(Icons.edit_rounded,
                      LanguageService.tr('تعديل', 'Edit'), AppColors.primary,
                      () async {
                    Navigator.pop(c);
                    if (await PinGuard.verify(context)) {
                      WalletDialogs.edit(context, wallet, _loadData);
                    }
                  }),
                  _action(Icons.delete_rounded,
                      LanguageService.tr('حذف', 'Delete'), AppColors.error,
                      () async {
                    Navigator.pop(c);
                    if (await PinGuard.verify(context)) {
                      WalletDialogs.delete(context, wallet, _loadData);
                    }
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

  Widget _action(IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: ThemeService.surface(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 11.5,
                color: ThemeService.text(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: PrivacyService.hide,
      builder: (context, hide, _) {
        final fmt = NumberFormat.currency(
          symbol: LanguageService.tr('ج', 'EGP'),
          decimalDigits: 0,
          locale: 'en_US',
        );
        final totalBalance =
            _wallets.fold<double>(0.0, (sum, w) => sum + w.balance);

        return Scaffold(
          backgroundColor: ThemeService.bg(context),
          appBar: AppBar(
            title: Text(
              LanguageService.tr('المحافظ', 'Wallets'),
              style: TextStyle(
                color: ThemeService.text(context),
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            actions: [
              IconButton(
                icon: Icon(
                  hide
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: ThemeService.text(context),
                ),
                onPressed: () => PrivacyService.toggle(),
              ),
              IconButton(
                icon: _syncing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      )
                    : const Icon(Icons.sync_rounded, color: AppColors.primary),
                onPressed: _syncing ? null : _syncSms,
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: _addWallet,
            child: const Icon(Icons.add_rounded),
          ),
          body: Column(
            children: [
              if (_wallets.isNotEmpty)
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(18),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF3B82F6), Color(0xFF1E40AF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.info.withOpacity(0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        LanguageService.tr(
                            'إجمالي أرصدة المحافظ', 'Total Wallets Balance'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        hide ? '****' : fmt.format(totalBalance),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: _wallets.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.account_balance_wallet_outlined,
                              size: 64,
                              color: ThemeService.textMuted(context)
                                  .withOpacity(0.5),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              LanguageService.tr('لا يوجد محافظ مضافة',
                                  'No wallets added'),
                              style: TextStyle(
                                color: ThemeService.textMuted(context),
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ReorderableListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _wallets.length,
                        onReorder: _onReorder,
                        itemBuilder: (c, i) {
                          final w = _wallets[i];
                          return Container(
                            key: ValueKey(w.id),
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: ThemeService.surface(context),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: ThemeService.border(context)),
                            ),
                            child: ListTile(
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                              leading: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: AppColors.info.withOpacity(0.14),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.account_balance_wallet_rounded,
                                  color: AppColors.info,
                                  size: 22,
                                ),
                              ),
                              title: Text(
                                w.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: ThemeService.text(context),
                                  fontSize: 14.5,
                                ),
                              ),
                              subtitle: Text(
                                '${LanguageService.tr('الليمت المتبقي:', 'Rem:')} ${hide ? '****' : fmt.format(w.remainingLimit)}',
                                style: TextStyle(
                                  color: ThemeService.textMuted(context),
                                  fontSize: 11.5,
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    hide ? '****' : fmt.format(w.balance),
                                    style: TextStyle(
                                      color: ThemeService.text(context),
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(Icons.drag_handle_rounded,
                                      color: ThemeService.textMuted(context),
                                      size: 20),
                                ],
                              ),
                              onTap: () => _showWalletOptions(w),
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
}
