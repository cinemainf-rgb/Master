import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../data/models/wallet.dart';

class WalletsScreen extends StatefulWidget {
  const WalletsScreen({super.key});
  @override
  State<WalletsScreen> createState() => _WalletsScreenState();
}

class _WalletsScreenState extends State<WalletsScreen> {
  List<Wallet> _wallets = [];
  double _cash = 0.0;
  bool _hideBalance = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      _wallets = DbService.getWallets();
      _cash = DbService.getCash();
      _hideBalance = DbService.isBalanceHidden();
    });
  }

  void _toggleHide() async {
    await DbService.setBalanceHidden(!_hideBalance);
    _loadData();
  }

  double get _totalWallets => _wallets.fold(0.0, (sum, w) => sum + w.balance);
  double get _totalAssets => _cash + _totalWallets;

  // ================= إضافة محفظة جديدة =================
  void _showAddWalletDialog() {
    final nameCtrl = TextEditingController();
    final limitCtrl = TextEditingController(text: '200000');
    final balanceCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('إضافة محفظة جديدة', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم المحفظة (فودافون، انستا...)')),
              const SizedBox(height: 12),
              TextField(controller: balanceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الرصيد الافتتاحي')),
              const SizedBox(height: 12),
              TextField(controller: limitCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ليمت الصادر الشهري')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.isEmpty) return;
              final newWallet = Wallet(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                name: nameCtrl.text,
                type: 'wallet',
                balance: double.tryParse(balanceCtrl.text) ?? 0,
                limit: double.tryParse(limitCtrl.text) ?? 200000,
                usedLimit: 0,
                monthKey: DbService.getCurrentMonthKey(),
              );
              await DbService.saveWallet(newWallet);
              _loadData();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('حفظ'),
          )
        ],
      ),
    );
  }

  // ================= إدارة العمليات (وارد / صادر) =================
  void _showTransactionDialog(Wallet wallet, bool isIn) {
    final amountCtrl = TextEditingController();
    final feeCtrl = TextEditingController(text: '0');
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          isIn ? 'وارد (تحويل لك)' : 'صادر (تحويل منك)', 
          style: TextStyle(color: isIn ? AppColors.success : AppColors.error, fontWeight: FontWeight.bold)
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(wallet.name, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 16),
            TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ الإجمالي')),
            const SizedBox(height: 12),
            TextField(controller: feeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'العمولة (الربح)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: isIn ? AppColors.success : AppColors.error),
            onPressed: () async {
              double amount = double.tryParse(amountCtrl.text) ?? 0;
              double fee = double.tryParse(feeCtrl.text) ?? 0;
              if (amount <= 0) return;

              String? error = await _processTransaction(wallet, isIn, amount, fee);
              
              if (error != null) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: AppColors.error));
              } else {
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: const Text('تأكيد', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  // 🌟 المنطق المحاسبي اللي إنت شرحته بالحرف
  Future<String?> _processTransaction(Wallet wallet, bool isIn, double amount, double fee) async {
    if (!isIn) {
      // صادر: المحفظة والليمت ينقصوا (المبلغ)، والنقدية تزيد (المبلغ + العمولة)
      if (amount > wallet.balance) return 'رصيد المحفظة لا يكفي!';
      if (amount > wallet.remainingLimit) return 'تجاوزت الليمت الشهري المتاح!';

      wallet.balance -= amount;
      wallet.usedLimit += amount;
      await DbService.setCash(_cash + amount + fee); // الكاش بيزيد المبلغ + العمولة
      
    } else {
      // وارد: المحفظة تزيد (الإجمالي)، والنقدية تنقص (المبلغ - العمولة)
      wallet.balance += amount;
      await DbService.setCash(_cash - (amount - fee)); // الكاش بيقل المبلغ - العمولة
    }

    await DbService.saveWallet(wallet);

    // تسجيل العملية عشان تظهر في التقارير
    await DbService.addOperation({
      'type': isIn ? 'WALLET_IN' : 'WALLET_OUT',
      'walletName': wallet.name,
      'amount': amount,
      'fee': fee,
      'date': DateTime.now().toIso8601String(),
    });

    _loadData();
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(symbol: 'ج', decimalDigits: 0, locale: 'ar_EG');
    final hideText = '****';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('الخزينة والمحافظ'),
        actions: [
          IconButton(
            icon: Icon(_hideBalance ? Icons.visibility_off : Icons.visibility, color: AppColors.primary),
            onPressed: _toggleHide,
          )
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: _showAddWalletDialog,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          // كارت إجمالي الأصول
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                const Text('إجمالي الأصول', style: TextStyle(color: Colors.white70, fontSize: 16)),
                const SizedBox(height: 8),
                Text(_hideBalance ? hideText : formatter.format(_totalAssets), style: const TextStyle(color: AppColors.gold, fontSize: 32, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildMiniStat('الخزنة (كاش)', _cash, formatter, hideText),
                    _buildMiniStat('المحافظ', _totalWallets, formatter, hideText),
                  ],
                )
              ],
            ),
          ),
          
          Expanded(
            child: _wallets.isEmpty
                ? const Center(child: Text('لا يوجد محافظ مضافة، اضغط + للإضافة', style: TextStyle(color: AppColors.textLight)))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _wallets.length,
                    itemBuilder: (context, index) {
                      final w = _wallets[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.black12),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                CircleAvatar(backgroundColor: AppColors.background, child: const Icon(Icons.account_balance_wallet, color: AppColors.primary)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(w.name, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16)),
                                      Text('المتبقي من الليمت: ${_hideBalance ? hideText : formatter.format(w.remainingLimit)}', style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
                                    ],
                                  ),
                                ),
                                Text(_hideBalance ? hideText : formatter.format(w.balance), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 18)),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.success)),
                                    onPressed: () => _showTransactionDialog(w, true),
                                    child: const Text('وارد', style: TextStyle(color: AppColors.success)),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.error)),
                                    onPressed: () => _showTransactionDialog(w, false),
                                    child: const Text('صادر', style: TextStyle(color: AppColors.error)),
                                  ),
                                ),
                              ],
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

  Widget _buildMiniStat(String title, double amount, NumberFormat formatter, String hideText) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        Text(_hideBalance ? hideText : formatter.format(amount), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
      ],
    );
  }
}
