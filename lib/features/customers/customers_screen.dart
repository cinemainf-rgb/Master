import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/privacy_service.dart';
import '../../core/services/theme_service.dart';
import '../../data/models/customer.dart';
import '../../data/models/transaction.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});
  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  List<Customer> _customers = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() => setState(() => _customers = DbService.getCustomers());

  void _showAddCustomerDialog() {
    final nameCtrl = TextEditingController();
    final amountCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ThemeService.card(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(LanguageService.tr('إضافة عميل / دين جديد', 'Add Customer / New Debt'), style: const TextStyle(color: AppColors.primary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: InputDecoration(labelText: LanguageService.tr('اسم العميل', 'Customer Name'))),
            const SizedBox(height: 12),
            TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: LanguageService.tr('المبلغ', 'Amount'))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(LanguageService.tr('إلغاء', 'Cancel'), style: const TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              if (nameCtrl.text.isEmpty || amountCtrl.text.isEmpty) return;
              // لو فيه عميل بنفس الاسم، نضيف عليه دين
              final existing = _customers.where((c) => c.name.trim() == nameCtrl.text.trim()).toList();
              if (existing.isNotEmpty) {
                final err = await DbService.addCustomerDebt(existing.first, double.tryParse(amountCtrl.text) ?? 0, LanguageService.tr('دين جديد', 'New Debt'));
                if (err != null) {
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: AppColors.error));
                  return;
                }
                _loadData();
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('تم إضافة الدين على العميل الموجود ✅', 'Debt added to existing customer ✅')), backgroundColor: AppColors.success));
                }
                return;
              }
              final newCustomer = Customer(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                name: nameCtrl.text,
                totalDebt: 0,
                paidAmount: 0,
                date: DateFormat('yyyy-MM-dd').format(DateTime.now()),
              );
              await DbService.saveCustomer(newCustomer);
              final err = await DbService.addCustomerDebt(newCustomer, double.tryParse(amountCtrl.text) ?? 0, LanguageService.tr('دين افتتاحي', 'Opening Debt'));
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

  void _showAddDebtDialog(Customer c) {
    final amountCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ThemeService.card(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('${LanguageService.tr('إضافة دين -', 'Add Debt -')} ${c.name}', style: const TextStyle(color: AppColors.primary, fontSize: 18)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: LanguageService.tr('المبلغ', 'Amount'))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(LanguageService.tr('إلغاء', 'Cancel'), style: const TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              double amount = double.tryParse(amountCtrl.text) ?? 0;
              if (amount <= 0) return;
              final err = await DbService.addCustomerDebt(c, amount, LanguageService.tr('دين إضافي', 'Additional Debt'));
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

  void _showPayDialog(Customer c) {
    final amountCtrl = TextEditingController(text: c.remaining.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ThemeService.card(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('${LanguageService.tr('سداد دفعة -', 'Payment -')} ${c.name}', style: const TextStyle(color: AppColors.primary, fontSize: 18)),
        content: TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: LanguageService.tr('المبلغ المدفوع', 'Paid Amount'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(LanguageService.tr('إلغاء', 'Cancel'), style: const TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
            onPressed: () async {
              double amount = double.tryParse(amountCtrl.text) ?? 0;
              if (amount <= 0) return;
              final err = await DbService.payCustomerDebt(c.id, amount);
              if (err != null) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: AppColors.error));
                return;
              }
              _loadData();
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(LanguageService.tr('تأكيد السداد', 'Confirm Payment'), style: const TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  void _showHistory(Customer c) {
    showModalBottomSheet(
      context: context,
      backgroundColor: ThemeService.bg(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return ValueListenableBuilder<bool>(
          valueListenable: PrivacyService.hide,
          builder: (context, hide, _) {
            var all = Hive.box('transactions').values.map((e) => Transaction.fromMap(e)).toList();
            var ops = all.where((t) => t.referenceId == c.id && t.method == 'CUSTOMER').toList().reversed.toList();
            final fmt = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0, locale: 'en_US');

            return Container(
              height: MediaQuery.of(context).size.height * 0.7,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${LanguageService.tr('سجل حركات:', 'History:')} ${c.name}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: ThemeService.text(context))),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ops.isEmpty
                      ? Center(child: Text(LanguageService.tr('لا يوجد حركات مسجلة', 'No transactions'), style: TextStyle(color: ThemeService.textLight(context))))
                      : ListView.builder(
                          itemCount: ops.length,
                          itemBuilder: (context, i) {
                            final op = ops[i];
                            bool isDebt = op.type == 'DEBT_ADD';
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: ThemeService.card(context), borderRadius: BorderRadius.circular(12), border: Border.all(color: ThemeService.border(context))),
                              child: Row(
                                children: [
                                  Icon(isDebt ? Icons.arrow_upward : Icons.arrow_downward, color: isDebt ? AppColors.error : AppColors.success),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(isDebt ? LanguageService.tr('أجل (دين)', 'Debt') : LanguageService.tr('سداد دفعة', 'Payment'), style: TextStyle(color: isDebt ? AppColors.error : AppColors.success, fontWeight: FontWeight.bold)),
                                        Text(op.date, style: TextStyle(color: ThemeService.textLight(context), fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  Text(hide ? '****' : fmt.format(op.amount), style: TextStyle(fontWeight: FontWeight.bold, color: isDebt ? AppColors.error : AppColors.success)),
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

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: PrivacyService.hide,
      builder: (context, hide, _) {
        final formatter = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0, locale: 'en_US');
        final totalDebts = _customers.fold(0.0, (sum, c) => sum + c.remaining);

        return Scaffold(
          backgroundColor: ThemeService.bg(context),
          appBar: AppBar(
            title: Text(LanguageService.tr('العملاء والديون', 'Customers & Debts'), style: TextStyle(color: ThemeService.text(context))),
            actions: [
              IconButton(
                icon: Icon(hide ? Icons.visibility_off : Icons.visibility, color: ThemeService.text(context)),
                onPressed: () => PrivacyService.toggle(),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(backgroundColor: AppColors.primary, onPressed: _showAddCustomerDialog, child: const Icon(Icons.add, color: Colors.white)),
          body: Column(
            children: [
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(20),
                width: double.infinity,
                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(LanguageService.tr('إجمالي الديون المستحقة', 'Total Outstanding Debts'), style: const TextStyle(color: Colors.white70, fontSize: 16)),
                    const SizedBox(height: 8),
                    Text(hide ? '****' : formatter.format(totalDebts), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              Expanded(
                child: _customers.isEmpty
                    ? Center(child: Text(LanguageService.tr('لا يوجد ديون مسجلة', 'No debts recorded'), style: TextStyle(color: ThemeService.textLight(context))))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _customers.length,
                        itemBuilder: (context, index) {
                          final c = _customers[index];
                          final isPaid = c.remaining <= 0;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: ThemeService.card(context),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: isPaid ? AppColors.success.withOpacity(0.5) : ThemeService.border(context)),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: isPaid ? AppColors.success.withOpacity(0.1) : ThemeService.bg(context),
                                      child: Icon(Icons.person, color: isPaid ? AppColors.success : AppColors.primary),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(c.name, style: TextStyle(color: ThemeService.text(context), fontWeight: FontWeight.bold, fontSize: 16)),
                                          Text('${LanguageService.tr('التاريخ:', 'Date:')} ${c.date}', style: TextStyle(color: ThemeService.textLight(context), fontSize: 12)),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(LanguageService.tr('المتبقي', 'Remaining'), style: TextStyle(color: isPaid ? AppColors.success : ThemeService.textLight(context), fontSize: 11)),
                                        Text(hide ? '****' : formatter.format(c.remaining), style: TextStyle(color: isPaid ? AppColors.success : AppColors.error, fontWeight: FontWeight.bold, fontSize: 16)),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.primary), padding: const EdgeInsets.symmetric(vertical: 8)),
                                        onPressed: () => _showHistory(c),
                                        icon: const Icon(Icons.history, size: 14, color: AppColors.primary),
                                        label: Text(LanguageService.tr('السجل', 'History'), style: const TextStyle(color: AppColors.primary, fontSize: 11)),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    if (!isPaid)
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold, foregroundColor: AppColors.primary, padding: const EdgeInsets.symmetric(vertical: 8)),
                                          onPressed: () => _showPayDialog(c),
                                          icon: const Icon(Icons.check, size: 14),
                                          label: Text(LanguageService.tr('سداد', 'Pay'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                        ),
                                      ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 8)),
                                        onPressed: () => _showAddDebtDialog(c),
                                        icon: const Icon(Icons.add, size: 14),
                                        label: Text(LanguageService.tr('دين', 'Debt'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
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
      },
    );
  }
}
