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

  void _showAddExpenseDialog() {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ThemeService.card(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(LanguageService.tr('إضافة مصروف جديد', 'Add New Expense'), style: const TextStyle(color: AppColors.primary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, decoration: InputDecoration(labelText: LanguageService.tr('بند المصروف', 'Expense Title'))),
            const SizedBox(height: 12),
            TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: LanguageService.tr('المبلغ', 'Amount'))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(LanguageService.tr('إلغاء', 'Cancel'), style: const TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              if (titleCtrl.text.isEmpty || amountCtrl.text.isEmpty) return;
              double amount = double.tryParse(amountCtrl.text) ?? 0;
              final newExpense = Expense(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                title: titleCtrl.text,
                amount: amount,
                date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
              );
              final err = await DbService.addExpense(newExpense);
              if (err != null) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: AppColors.error));
                return;
              }
              _loadData();
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(LanguageService.tr('حفظ', 'Save'), style: const TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  void _showEditExpenseDialog(Expense e) {
    final titleCtrl = TextEditingController(text: e.title);
    final amountCtrl = TextEditingController(text: e.amount.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ThemeService.card(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(LanguageService.tr('تعديل مصروف', 'Edit Expense'), style: const TextStyle(color: AppColors.primary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, decoration: InputDecoration(labelText: LanguageService.tr('بند المصروف', 'Expense Title'))),
            const SizedBox(height: 12),
            TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: LanguageService.tr('المبلغ', 'Amount'))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(LanguageService.tr('إلغاء', 'Cancel'), style: const TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              if (titleCtrl.text.isEmpty || amountCtrl.text.isEmpty) return;
              double amount = double.tryParse(amountCtrl.text) ?? 0;
              final updated = Expense(
                id: e.id,
                title: titleCtrl.text,
                amount: amount,
                date: e.date,
              );
              final err = await DbService.updateExpense(updated);
              if (err != null) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: AppColors.error));
                return;
              }
              _loadData();
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(LanguageService.tr('حفظ', 'Save'), style: const TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  void _showDeleteExpenseDialog(Expense e) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ThemeService.card(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(LanguageService.tr('حذف المصروف؟', 'Delete Expense?'), style: const TextStyle(color: AppColors.error)),
        content: Text('${LanguageService.tr('هيتم حذف', 'Will delete')} "${e.title}" ${LanguageService.tr('وإرجاع المبلغ للخزنة.', 'and refund to cash.')}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(LanguageService.tr('إلغاء', 'Cancel'), style: const TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              await DbService.deleteExpense(e.id);
              _loadData();
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(LanguageService.tr('حذف', 'Delete'), style: const TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: PrivacyService.hide,
      builder: (context, hide, _) {
        final formatter = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0, locale: 'en_US');
        final total = _expenses.fold(0.0, (sum, e) => sum + e.amount);

        return Scaffold(
          backgroundColor: ThemeService.bg(context),
          appBar: AppBar(
            title: Text(LanguageService.tr('المصروفات', 'Expenses'), style: TextStyle(color: ThemeService.text(context))),
            actions: [
              IconButton(
                icon: Icon(hide ? Icons.visibility_off : Icons.visibility, color: ThemeService.text(context)),
                onPressed: () => PrivacyService.toggle(),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(backgroundColor: AppColors.primary, onPressed: _showAddExpenseDialog, child: const Icon(Icons.add, color: Colors.white)),
          body: Column(
            children: [
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(20),
                width: double.infinity,
                decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(LanguageService.tr('إجمالي المصروفات', 'Total Expenses'), style: const TextStyle(color: Colors.white70, fontSize: 16)),
                    const SizedBox(height: 8),
                    Text(hide ? '****' : formatter.format(total), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              Expanded(
                child: _expenses.isEmpty
                    ? Center(child: Text(LanguageService.tr('لا يوجد مصروفات', 'No expenses'), style: TextStyle(color: ThemeService.textLight(context))))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _expenses.length,
                        itemBuilder: (context, index) {
                          final e = _expenses[index];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: ThemeService.card(context), borderRadius: BorderRadius.circular(16), border: Border.all(color: ThemeService.border(context))),
                            child: Row(
                              children: [
                                CircleAvatar(backgroundColor: AppColors.error.withOpacity(0.1), child: const Icon(Icons.money_off, color: AppColors.error)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(e.title, style: TextStyle(color: ThemeService.text(context), fontWeight: FontWeight.bold, fontSize: 16)),
                                      Text(e.date, style: TextStyle(color: ThemeService.textLight(context), fontSize: 12)),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(hide ? '****' : formatter.format(e.amount), style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.bold, fontSize: 16)),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                                          onPressed: () => _showEditExpenseDialog(e),
                                          tooltip: LanguageService.tr('تعديل', 'Edit'),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete, color: AppColors.error, size: 20),
                                          onPressed: () => _showDeleteExpenseDialog(e),
                                          tooltip: LanguageService.tr('حذف', 'Delete'),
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
