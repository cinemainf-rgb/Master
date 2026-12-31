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
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ThemeService.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          LanguageService.tr(
              'إضافة عميل / دين جديد', 'Add Customer / New Debt'),
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText:
                    LanguageService.tr('اسم العميل', 'Customer Name'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: LanguageService.tr('المبلغ', 'Amount'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              decoration: InputDecoration(
                labelText: LanguageService.tr(
                    'البند (بضاعة / قرض / فاتورة)', 'Item (Goods / Loan / Bill)'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(LanguageService.tr('إلغاء', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.isEmpty || amountCtrl.text.isEmpty) return;
              final noteText = noteCtrl.text.trim().isEmpty
                  ? LanguageService.tr('دين جديد', 'New Debt')
                  : noteCtrl.text.trim();
              final existing = _customers
                  .where((c) => c.name.trim() == nameCtrl.text.trim())
                  .toList();
              if (existing.isNotEmpty) {
                final err = await DbService.addCustomerDebt(
                  existing.first,
                  double.tryParse(amountCtrl.text) ?? 0,
                  noteText,
                );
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
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(LanguageService.tr(
                        'تم إضافة الدين', 'Debt added')),
                    backgroundColor: AppColors.success,
                  ));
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
              final err = await DbService.addCustomerDebt(
                newCustomer,
                double.tryParse(amountCtrl.text) ?? 0,
                noteText,
              );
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
      ),
    );
  }

  void _showAddDebtDialog(Customer c) {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ThemeService.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          '${LanguageService.tr('إضافة دين -', 'Add Debt -')} ${c.name}',
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: LanguageService.tr('المبلغ', 'Amount'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              decoration: InputDecoration(
                labelText: LanguageService.tr(
                    'البند (بضاعة / قرض / فاتورة)', 'Item (Goods / Loan / Bill)'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(LanguageService.tr('إلغاء', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              double amount = double.tryParse(amountCtrl.text) ?? 0;
              if (amount <= 0) return;
              final noteText = noteCtrl.text.trim().isEmpty
                  ? LanguageService.tr('دين إضافي', 'Additional Debt')
                  : noteCtrl.text.trim();
              final err = await DbService.addCustomerDebt(c, amount, noteText);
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
      ),
    );
  }

  void _showPayDialog(Customer c) {
    final amountCtrl = TextEditingController(text: c.remaining.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ThemeService.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          '${LanguageService.tr('سداد دفعة -', 'Payment -')} ${c.name}',
          style: const TextStyle(
            color: AppColors.success,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        content: TextField(
          controller: amountCtrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText:
                LanguageService.tr('المبلغ المدفوع', 'Paid Amount'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(LanguageService.tr('إلغاء', 'Cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
            onPressed: () async {
              double amount = double.tryParse(amountCtrl.text) ?? 0;
              if (amount <= 0) return;
              final err = await DbService.payCustomerDebt(c.id, amount);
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
            child: Text(LanguageService.tr('تأكيد السداد', 'Confirm Payment')),
          ),
        ],
      ),
    );
  }

  void _showHistory(Customer c) {
    showModalBottomSheet(
      context: context,
      backgroundColor: ThemeService.bg(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return ValueListenableBuilder<bool>(
          valueListenable: PrivacyService.hide,
          builder: (context, hide, _) {
            var all = Hive.box('transactions')
                .values
                .map((e) => Transaction.fromMap(e))
                .toList();
            var ops = all
                .where(
                    (t) => t.referenceId == c.id && t.method == 'CUSTOMER')
                .toList()
                .reversed
                .toList();
            final fmt = NumberFormat.currency(
              symbol: LanguageService.tr('ج', 'EGP'),
              decimalDigits: 0,
              locale: 'en_US',
            );

            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: ThemeService.border(context),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(Icons.receipt_long_rounded,
                          color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text(
                        '${LanguageService.tr('سجل حركات:', 'History:')} ${c.name}',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: ThemeService.text(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ops.isEmpty
                        ? Center(
                            child: Text(
                              LanguageService.tr('لا يوجد حركات مسجلة',
                                  'No transactions'),
                              style: TextStyle(
                                color: ThemeService.textMuted(context),
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          )
                        : ListView.builder(
                            itemCount: ops.length,
                            itemBuilder: (context, i) {
                              final op = ops[i];
                              final isDebt = op.type == 'DEBT_ADD';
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
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: (isDebt
                                                ? AppColors.error
                                                : AppColors.success)
                                            .withOpacity(0.14),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        isDebt
                                            ? Icons.arrow_upward_rounded
                                            : Icons.arrow_downward_rounded,
                                        color: isDebt
                                            ? AppColors.error
                                            : AppColors.success,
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
                                            isDebt
                                                ? LanguageService.tr(
                                                    'أجل (دين)', 'Debt')
                                                : LanguageService.tr(
                                                    'سداد دفعة', 'Payment'),
                                            style: TextStyle(
                                              color: isDebt
                                                  ? AppColors.error
                                                  : AppColors.success,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13,
                                            ),
                                          ),
                                          if (op.note.isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                  top: 2),
                                              child: Text(
                                                '📌 ${op.note}',
                                                style: TextStyle(
                                                  color: ThemeService
                                                      .textMuted(context),
                                                  fontSize: 11,
                                                  fontStyle: FontStyle.italic,
                                                ),
                                              ),
                                            ),
                                          Text(
                                            op.date,
                                            style: TextStyle(
                                              color: ThemeService.textMuted(
                                                  context),
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      hide ? '****' : fmt.format(op.amount),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        color: isDebt
                                            ? AppColors.error
                                            : AppColors.success,
                                        fontSize: 13.5,
                                      ),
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
      },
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
        final totalDebts =
            _customers.fold<double>(0.0, (sum, c) => sum + c.remaining);

        return Scaffold(
          backgroundColor: ThemeService.bg(context),
          appBar: AppBar(
            title: Text(
              LanguageService.tr('العملاء والديون', 'Customers & Debts'),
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
            onPressed: _showAddCustomerDialog,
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
                          'إجمالي الديون المستحقة', 'Total Outstanding Debts'),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      hide ? '****' : formatter.format(totalDebts),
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
                child: _customers.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.people_outline_rounded,
                              size: 64,
                              color: ThemeService.textMuted(context)
                                  .withOpacity(0.5),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              LanguageService.tr('لا يوجد ديون مسجلة',
                                  'No debts recorded'),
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
                        itemCount: _customers.length,
                        itemBuilder: (context, index) {
                          final c = _customers[index];
                          final isPaid = c.remaining <= 0;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: ThemeService.surface(context),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isPaid
                                    ? AppColors.success.withOpacity(0.5)
                                    : ThemeService.border(context),
                              ),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: (isPaid
                                                ? AppColors.success
                                                : AppColors.primary)
                                            .withOpacity(0.14),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.person_rounded,
                                        color: isPaid
                                            ? AppColors.success
                                            : AppColors.primary,
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            c.name,
                                            style: TextStyle(
                                              color:
                                                  ThemeService.text(context),
                                              fontWeight: FontWeight.w800,
                                              fontSize: 15,
                                            ),
                                          ),
                                          Text(
                                            '${LanguageService.tr('التاريخ:', 'Date:')} ${c.date}',
                                            style: TextStyle(
                                              color: ThemeService.textMuted(
                                                  context),
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          LanguageService.tr(
                                              'المتبقي', 'Remaining'),
                                          style: TextStyle(
                                            color: isPaid
                                                ? AppColors.success
                                                : ThemeService.textMuted(
                                                    context),
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          hide
                                              ? '****'
                                              : formatter.format(c.remaining),
                                          style: TextStyle(
                                            color: isPaid
                                                ? AppColors.success
                                                : AppColors.error,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          side: const BorderSide(
                                              color: AppColors.primary),
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 10),
                                        ),
                                        onPressed: () => _showHistory(c),
                                        icon: const Icon(
                                            Icons.history_rounded,
                                            size: 14,
                                            color: AppColors.primary),
                                        label: Text(
                                          LanguageService.tr('السجل', 'History'),
                                          style: const TextStyle(
                                              color: AppColors.primary,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    if (!isPaid)
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.gold,
                                            foregroundColor: AppColors.bg,
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 10),
                                          ),
                                          onPressed: () => _showPayDialog(c),
                                          icon: const Icon(Icons.check_rounded,
                                              size: 14),
                                          label: Text(
                                            LanguageService.tr('سداد', 'Pay'),
                                            style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800),
                                          ),
                                        ),
                                      ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.primary,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 10),
                                        ),
                                        onPressed: () => _showAddDebtDialog(c),
                                        icon: const Icon(Icons.add_rounded,
                                            size: 14),
                                        label: Text(
                                          LanguageService.tr('دين', 'Debt'),
                                          style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800),
                                        ),
                                      ),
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
