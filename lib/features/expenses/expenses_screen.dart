import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/privacy_service.dart';
import '../../core/services/theme_service.dart';
import '../../data/models/expense.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});
  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  List<Expense> _expenses = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      _expenses = DbService.getExpenses().reversed.toList();
    });
  }

  Future<void> _showAddExpenseDialog() async {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    String paymentMethod = 'CASH';
    String? walletId;
    final wallets = DbService.getWallets();
    final cash = DbService.getCash();
    final fmt = NumberFormat.currency(
      symbol: LanguageService.tr('ج', 'EGP'),
      decimalDigits: 0,
      locale: 'en_US',
    );

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSt) {
          return AlertDialog(
            backgroundColor: ThemeService.surface(context),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              LanguageService.tr('إضافة مصروف جديد', 'Add New Expense'),
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleCtrl,
                    style: TextStyle(
                        color: ThemeService.text(context), fontSize: 14),
                    decoration: InputDecoration(
                      labelText:
                          LanguageService.tr('بند المصروف', 'Expense Title'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    style: TextStyle(
                        color: ThemeService.text(context), fontSize: 14),
                    decoration: InputDecoration(
                      labelText: LanguageService.tr('المبلغ', 'Amount'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: paymentMethod,
                    decoration: InputDecoration(
                      labelText: LanguageService.tr(
                          'مصدر الدفع', 'Payment Source'),
                      prefixIcon: const Icon(Icons.payment_rounded,
                          color: AppColors.primary, size: 20),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'CASH',
                        child: Text(
                          '💵 ${LanguageService.tr('كاش (الخزنة)', 'Cash (drawer)')} — ${fmt.format(cash)}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'WALLET',
                        child: Text(
                          '📱 ${LanguageService.tr('محفظة إلكترونية', 'E-Wallet')}',
                        ),
                      ),
                    ],
                    onChanged: (v) => setSt(() => paymentMethod = v!),
                  ),
                  if (paymentMethod == 'WALLET') ...[
                    const SizedBox(height: 12),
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
                        value: walletId,
                        decoration: InputDecoration(
                          labelText:
                              LanguageService.tr('اختر المحفظة', 'Select Wallet'),
                          prefixIcon: const Icon(
                              Icons.account_balance_wallet_rounded,
                              color: AppColors.info,
                              size: 20),
                        ),
                        items: wallets
                            .map((w) => DropdownMenuItem(
                                  value: w.id,
                                  child: Text(
                                      '${w.name} (${fmt.format(w.balance)})',
                                      overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) => setSt(() => walletId = v),
                      ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(LanguageService.tr('إلغاء', 'Cancel')),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (titleCtrl.text.isEmpty || amountCtrl.text.isEmpty) return;
                  if (paymentMethod == 'WALLET' && walletId == null) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(LanguageService.tr(
                            'اختر المحفظة!', 'Select wallet!')),
                        backgroundColor: AppColors.error,
                      ));
                    }
                    return;
                  }
                  double amount = double.tryParse(amountCtrl.text) ?? 0;
                  final newExpense = Expense(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    title: titleCtrl.text,
                    amount: amount,
                    date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
                    paymentMethod: paymentMethod,
                    walletId: walletId,
                  );
                  final err = await DbService.addExpense(newExpense);
                  if (err != null) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(err),
                        backgroundColor: AppColors.error,
                      ));
                    }
                    return;
                  }
                  _loadData();
                  if (context.mounted) Navigator.pop(context);
                },
                child: Text(LanguageService.tr('حفظ', 'Save')),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showEditExpenseDialog(Expense e) {
    final titleCtrl = TextEditingController(text: e.title);
    final amountCtrl = TextEditingController(text: e.amount.toString());
    String paymentMethod = e.paymentMethod;
    String? walletId = e.walletId;
    final wallets = DbService.getWallets();
    final cash = DbService.getCash();
    final fmt = NumberFormat.currency(
      symbol: LanguageService.tr('ج', 'EGP'),
      decimalDigits: 0,
      locale: 'en_US',
    );

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSt) {
          return AlertDialog(
            backgroundColor: ThemeService.surface(context),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              LanguageService.tr('تعديل مصروف', 'Edit Expense'),
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleCtrl,
                    style: TextStyle(
                        color: ThemeService.text(context), fontSize: 14),
                    decoration: InputDecoration(
                      labelText:
                          LanguageService.tr('بند المصروف', 'Expense Title'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    style: TextStyle(
                        color: ThemeService.text(context), fontSize: 14),
                    decoration: InputDecoration(
                      labelText: LanguageService.tr('المبلغ', 'Amount'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: paymentMethod,
                    decoration: InputDecoration(
                      labelText: LanguageService.tr(
                          'مصدر الدفع', 'Payment Source'),
                      prefixIcon: const Icon(Icons.payment_rounded,
                          color: AppColors.primary, size: 20),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'CASH',
                        child: Text(
                          '💵 ${LanguageService.tr('كاش (الخزنة)', 'Cash (drawer)')} — ${fmt.format(cash)}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'WALLET',
                        child: Text(
                          '📱 ${LanguageService.tr('محفظة إلكترونية', 'E-Wallet')}',
                        ),
                      ),
                    ],
                    onChanged: (v) => setSt(() => paymentMethod = v!),
                  ),
                  if (paymentMethod == 'WALLET') ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: walletId,
                      decoration: InputDecoration(
                        labelText:
                            LanguageService.tr('اختر المحفظة', 'Select Wallet'),
                        prefixIcon: const Icon(
                            Icons.account_balance_wallet_rounded,
                            color: AppColors.info,
                            size: 20),
                      ),
                      items: wallets
                          .map((w) => DropdownMenuItem(
                                value: w.id,
                                child: Text(
                                    '${w.name} (${fmt.format(w.balance)})',
                                    overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) => setSt(() => walletId = v),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(LanguageService.tr('إلغاء', 'Cancel')),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (titleCtrl.text.isEmpty || amountCtrl.text.isEmpty) return;
                  if (paymentMethod == 'WALLET' && walletId == null) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(LanguageService.tr(
                            'اختر المحفظة!', 'Select wallet!')),
                        backgroundColor: AppColors.error,
                      ));
                    }
                    return;
                  }
                  double amount = double.tryParse(amountCtrl.text) ?? 0;
                  final updated = Expense(
                    id: e.id,
                    title: titleCtrl.text,
                    amount: amount,
                    date: e.date,
                    paymentMethod: paymentMethod,
                    walletId: walletId,
                  );
                  final err = await DbService.updateExpense(updated);
                  if (err != null) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(err),
                        backgroundColor: AppColors.error,
                      ));
                    }
                    return;
                  }
                  _loadData();
                  if (context.mounted) Navigator.pop(context);
                },
                child: Text(LanguageService.tr('حفظ', 'Save')),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showDeleteExpenseDialog(Expense e) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ThemeService.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          LanguageService.tr('حذف المصروف؟', 'Delete Expense?'),
          style: const TextStyle(
              color: AppColors.error, fontWeight: FontWeight.w800),
        ),
        content: Text(
          '${LanguageService.tr('هيتم حذف', 'Will delete')} "${e.title}" ${LanguageService.tr('وإرجاع المبلغ للمصدر الأصلي.', 'and refund to original source.')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(LanguageService.tr('إلغاء', 'Cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              await DbService.deleteExpense(e.id);
              _loadData();
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(LanguageService.tr('حذف', 'Delete')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: PrivacyService.hide,
      builder: (context, hide, _) {
        final formatter = NumberFormat.currency(
          symbol: LanguageService.tr('ج', 'EGP'),
          decimalDigits: 0,
          locale: 'en_US',
        );
        final total = _expenses.fold<double>(0.0, (sum, e) => sum + e.amount);

        return Scaffold(
          backgroundColor: ThemeService.bg(context),
          appBar: AppBar(
            title: Text(
              LanguageService.tr('المصروفات', 'Expenses'),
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
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: _showAddExpenseDialog,
            child: const Icon(Icons.add_rounded),
          ),
          body: Column(
            children: [
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(18),
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFEF4444), Color(0xFF991B1B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.error.withOpacity(0.4),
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
                          'إجمالي المصروفات', 'Total Expenses'),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      hide ? '****' : formatter.format(total),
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
                child: _expenses.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.money_off_rounded,
                              size: 64,
                              color: ThemeService.textMuted(context)
                                  .withOpacity(0.5),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              LanguageService.tr(
                                  'لا يوجد مصروفات', 'No expenses'),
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
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _expenses.length,
                        itemBuilder: (context, index) {
                          final e = _expenses[index];
                          final isWallet = e.paymentMethod == 'WALLET';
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
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: AppColors.error.withOpacity(0.14),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    isWallet
                                        ? Icons.account_balance_wallet_rounded
                                        : Icons.money_off_rounded,
                                    color: AppColors.error,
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
                                        e.title,
                                        style: TextStyle(
                                          color: ThemeService.text(context),
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 5, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: (isWallet
                                                      ? AppColors.info
                                                      : AppColors.success)
                                                  .withOpacity(0.14),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              isWallet
                                                  ? '📱 ${LanguageService.tr('محفظة', 'Wallet')}'
                                                  : '💵 ${LanguageService.tr('كاش', 'Cash')}',
                                              style: TextStyle(
                                                fontSize: 9,
                                                fontWeight: FontWeight.w800,
                                                color: isWallet
                                                    ? AppColors.info
                                                    : AppColors.success,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            e.date,
                                            style: TextStyle(
                                              color: ThemeService.textMuted(
                                                  context),
                                              fontSize: 10.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      hide
                                          ? '****'
                                          : formatter.format(e.amount),
                                      style: const TextStyle(
                                        color: AppColors.error,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.edit_rounded,
                                              color: AppColors.info,
                                              size: 18),
                                          onPressed: () =>
                                              _showEditExpenseDialog(e),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                              Icons.delete_rounded,
                                              color: AppColors.error,
                                              size: 18),
                                          onPressed: () =>
                                              _showDeleteExpenseDialog(e),
                                        ),
                                      ],
                                    ),
                                  ],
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
  }
}
