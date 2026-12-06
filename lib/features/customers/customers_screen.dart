import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../data/models/customer.dart';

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

  void _loadData() {
    setState(() {
      _customers = DbService.getCustomers();
    });
  }

  void _showAddCustomerDialog() {
    final nameCtrl = TextEditingController();
    final amountCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('إضافة دين جديد', style: TextStyle(color: AppColors.primary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم العميل')),
            const SizedBox(height: 12),
            TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              if (nameCtrl.text.isEmpty || amountCtrl.text.isEmpty) return;
              final newCustomer = Customer(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                name: nameCtrl.text,
                totalDebt: double.tryParse(amountCtrl.text) ?? 0,
                paidAmount: 0,
                date: DateFormat('yyyy-MM-dd').format(DateTime.now()),
              );
              await DbService.saveCustomer(newCustomer);
              _loadData();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('حفظ', style: TextStyle(color: Colors.white)),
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
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('سداد دفعة - ${c.name}', style: const TextStyle(color: AppColors.primary, fontSize: 18)),
        content: TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ المدفوع')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
            onPressed: () async {
              double amount = double.tryParse(amountCtrl.text) ?? 0;
              if (amount <= 0) return;
              await DbService.payCustomerDebt(c.id, amount);
              _loadData();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('تأكيد السداد', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(symbol: 'ج', decimalDigits: 0, locale: 'ar_EG');
    final totalDebts = _customers.fold(0.0, (sum, c) => sum + c.remaining);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('العملاء والديون')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: _showAddCustomerDialog,
        child: const Icon(Icons.add, color: Colors.white),
      ),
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
                const Text('إجمالي الديون المستحقة', style: TextStyle(color: Colors.white70, fontSize: 16)),
                const SizedBox(height: 8),
                Text(formatter.format(totalDebts), style: const TextStyle(color: AppColors.gold, fontSize: 28, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Expanded(
            child: _customers.isEmpty
                ? const Center(child: Text('لا يوجد ديون مسجلة', style: TextStyle(color: AppColors.textLight)))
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
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: isPaid ? AppColors.success.withOpacity(0.5) : Colors.black12),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: isPaid ? AppColors.success.withOpacity(0.1) : AppColors.background,
                                  child: Icon(Icons.person, color: isPaid ? AppColors.success : AppColors.primary),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(c.name, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16)),
                                      Text('التاريخ: ${c.date}', style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('المتبقي', style: TextStyle(color: isPaid ? AppColors.success : AppColors.textLight, fontSize: 11)),
                                    Text(formatter.format(c.remaining), style: TextStyle(color: isPaid ? AppColors.success : AppColors.error, fontWeight: FontWeight.bold, fontSize: 16)),
                                  ],
                                ),
                              ],
                            ),
                            if (!isPaid) ...[
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text('المدفوع: ${formatter.format(c.paidAmount)} / ${formatter.format(c.totalDebt)}', style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold, foregroundColor: AppColors.primary, minimumSize: const Size(80, 30)),
                                    onPressed: () => _showPayDialog(c),
                                    child: const Text('سداد', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                  )
                                ],
                              )
                            ] else ...[
                              const SizedBox(height: 8),
                              const Align(alignment: Alignment.centerRight, child: Text('تم السداد بالكامل ✅', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold, fontSize: 12))),
                            ]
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
}
