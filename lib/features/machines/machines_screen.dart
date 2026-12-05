import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../data/models/machine.dart';
import '../../data/models/wallet.dart';

class MachinesScreen extends StatefulWidget {
  const MachinesScreen({super.key});
  @override
  State<MachinesScreen> createState() => _MachinesScreenState();
}

class _MachinesScreenState extends State<MachinesScreen> {
  List<Machine> _machines = [];
  bool _hideBalance = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      _machines = DbService.getMachines();
      _hideBalance = DbService.isBalanceHidden();
    });
  }

  void _toggleHide() async {
    await DbService.setBalanceHidden(!_hideBalance);
    _loadData();
  }

  double get _totalBalances => _machines.fold(0.0, (sum, m) => sum + m.balance);
  double get _totalCommissions => _machines.fold(0.0, (sum, m) => sum + m.totalCommission);

  // إضافة ماكينة
  void _showAddMachineDialog() {
    final nameCtrl = TextEditingController();
    final balanceCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('إضافة ماكينة جديدة', style: TextStyle(color: AppColors.primary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم الماكينة (فوري، أمان..)')),
            const SizedBox(height: 12),
            TextField(controller: balanceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الرصيد الافتتاحي')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.isEmpty) return;
              final newMachine = Machine(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                name: nameCtrl.text,
                balance: double.tryParse(balanceCtrl.text) ?? 0,
                totalCommission: 0,
              );
              await DbService.saveMachine(newMachine);
              _loadData();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('حفظ', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  // عملية سحب
  void _showOpDialog(Machine machine) {
    final amountCtrl = TextEditingController();
    final commissionCtrl = TextEditingController(text: '0');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('عملية سحب (للعميل)', style: TextStyle(color: AppColors.primary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(machine.name, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ المسحوب')),
            const SizedBox(height: 12),
            TextField(controller: commissionCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'العمولة (الربح)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () async {
              double amount = double.tryParse(amountCtrl.text) ?? 0;
              double comm = double.tryParse(commissionCtrl.text) ?? 0;
              if (amount <= 0) return;
              if (amount > machine.balance) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('رصيد المكنة لا يكفي!'), backgroundColor: AppColors.error));
                return;
              }
              await DbService.addMachineOp(machine.id, 'سحب كاش', amount, comm);
              _loadData();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('تأكيد', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  // شحن رصيد
  void _showRechargeDialog(Machine machine) {
    final amountCtrl = TextEditingController();
    String payMethod = 'CASH';
    final wallets = DbService.getWallets();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSt) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('شحن رصيد المكنة', style: TextStyle(color: AppColors.primary)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(machine.name, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: payMethod,
                items: [
                  const DropdownMenuItem(value: 'CASH', child: Text('من الخزنة (كاش)')),
                  ...wallets.map((w) => DropdownMenuItem(value: w.id, child: Text('من: ${w.name}'))),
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
                await DbService.rechargeMachine(machine.id, amount, payMethod);
                _loadData();
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('تأكيد', style: TextStyle(color: Colors.white)),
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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('الماكينات والمدفوعات'),
        actions: [
          IconButton(icon: Icon(_hideBalance ? Icons.visibility_off : Icons.visibility, color: AppColors.primary), onPressed: _toggleHide),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: _showAddMachineDialog,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          // كارت الملخص
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            width: double.infinity,
            decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(20)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('إجمالي أرصدة المكن', style: TextStyle(color: Colors.white70, fontSize: 14)),
                    const SizedBox(height: 8),
                    Text(_hideBalance ? hideText : formatter.format(_totalBalances), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('إجمالي العمولات', style: TextStyle(color: Colors.white70, fontSize: 14)),
                    const SizedBox(height: 8),
                    Text(_hideBalance ? hideText : formatter.format(_totalCommissions), style: const TextStyle(color: AppColors.gold, fontSize: 22, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ),
          
          Expanded(
            child: _machines.isEmpty
                ? const Center(child: Text('لا يوجد مكن مضافة', style: TextStyle(color: AppColors.textLight)))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _machines.length,
                    itemBuilder: (context, index) {
                      final m = _machines[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                CircleAvatar(backgroundColor: AppColors.background, child: const Icon(Icons.point_of_sale, color: AppColors.primary)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(m.name, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16)),
                                      Text('عمولات: ${_hideBalance ? hideText : formatter.format(m.totalCommission)}', style: const TextStyle(color: AppColors.success, fontSize: 12)),
                                    ],
                                  ),
                                ),
                                Text(_hideBalance ? hideText : formatter.format(m.balance), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 18)),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                                    onPressed: () => _showOpDialog(m),
                                    child: const Text('سحب'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.primary)),
                                    onPressed: () => _showRechargeDialog(m),
                                    child: const Text('شحن رصيد', style: TextStyle(color: AppColors.primary)),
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
}
