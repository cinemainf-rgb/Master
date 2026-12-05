import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../data/models/debt.dart';

class DebtsScreen extends StatefulWidget {
  const DebtsScreen({super.key});
  @override
  State<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends State<DebtsScreen> {
  List<Debt> _debts = [];
  bool _hideBalance = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      _debts = DbService.getDebts();
      _hideBalance = DbService.isBalanceHidden();
    });
  }

  void _toggleHide() async {
    await DbService.setBalanceHidden(!_hideBalance);
    _loadData();
  }

  // إضافة دين جديد
  void _showAddDebtDialog() {
    final nameCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('إضافة دين (أجل)', style: TextStyle(color: AppColors.primary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم العميل')),
            const SizedBox(height: 12),
            TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ')),
            const SizedBox(height: 12),
            TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.isEmpty || amountCtrl.text.isEmpty) return;
              final newDebt = Debt(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                customerName: nameCtrl.text,
                totalAmount: double.tryParse(amountCtrl.text) ?? 0,
                paidAmount: 0,
                date: DateFormat('yyyy-MM-dd').format(DateTime.now()),
                note: noteCtrl.text,
              );
              await DbService.saveDebt(newDebt);
              _loadData();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('حفظ', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  // تسجيل دفعة (سداد)
  void _showPayDialog(Debt debt) {
    final amountCtrl = TextEditingController(text: debt.remaining.toString());
    String payMethod = 'CASH';
    final wallets = DbService.getWallets();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSt) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('سداد دفعة - ${debt.customerName}', style: const TextStyle(color: AppColors.primary, fontSize: 18)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ المدفوع')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: payMethod,
                items: [
                  const DropdownMenuItem(value: 'CASH', child: Text('الخزنة (كاش)')),
                  ...wallets.map((w) => DropdownMenuItem(value: w.id, child: Text(w.name))),
                ],
                onChanged: (v) => setSt(() => payMethod = v!),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              onPressed: () async {
                double amount = double.tryParse(amountCtrl.text) ?? 0;
                if (amount <= 0) return;
                await DbService.payDebt(debt.id, amount, payMethod);
                _loadData();
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('تأكيد السداد', style: TextStyle(color: Colors.white)),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(symbol: 'ج', decimalDigits: 0, locale: 'ar_EG');
    final hideText = '****';
    final totalRemaining = _debts.fold(0.0, (sum, d) => sum + d.remaining);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('العملاء والديون (الأجل)'),
        actions: [
          IconButton(
            icon: Icon(_hideBalance ? Icons.visibility_off : Icons.visibility, color: AppColors.primary),
            onPressed: _toggleHide,
          )
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: _showAddDebtDialog,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          // كارت إجمالي الديون
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            width: double.infinity,
            decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(20)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('إجمالي الديون (الأجل)', style: TextStyle(color: Colors.white70, fontSize: 16)),
                const SizedBox(height: 8),
                Text(_hideBalance ? hideText : formatter.format(totalRemaining), style: const TextStyle(color: AppColors.gold, fontSize: 28, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          
          Expanded(
            child: _debts.isEmpty
                ? const Center(child: Text('لا يوجد ديون مسجلة', style: TextStyle(color: AppColors.textLight)))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _debts.length,
                    itemBuilder: (context, index) {
                      final d = _debts[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: d.isPaid ? AppColors.success.withOpacity(0.5) : Colors.black12),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: d.isPaid ? AppColors.success.withOpacity(0.1) : AppColors.background,
                                  child: Icon(Icons.person, color: d.isPaid ? AppColors.success : AppColors.primary),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(d.customerName, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16)),
                                      Text('التاريخ: ${d.date}', style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('المتبقي', style: TextStyle(color: d.isPaid ? AppColors.success : AppColors.textLight, fontSize: 11)),
                                    Text(_hideBalance ? hideText : formatter.format(d.remaining), style: TextStyle(color: d.isPaid ? AppColors.success : AppColors.error, fontWeight: FontWeight.bold, fontSize: 16)),
                                  ],
                                ),
                              ],
                            ),
                            if (!d.isPaid) ...[
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text('المدفوع: ${_hideBalance ? hideText : formatter.format(d.paidAmount)} / ${_hideBalance ? hideText : formatter.format(d.totalAmount)}', style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.gold,
                                      foregroundColor: AppColors.primary,
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      minimumSize: Size.zero,
                                    ),
                                    onPressed: () => _showPayDialog(d),
                                    child: const Text('سداد', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                  )
                                ],
                              )
                            ] else ...[
                              const SizedBox(height: 8),
                              const Align(
                                alignment: Alignment.centerRight,
                                child: Text('تم السداد بالكامل ✅', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold, fontSize: 12)),
                              )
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
