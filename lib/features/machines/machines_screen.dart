import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/printer_service.dart';
import '../../data/models/machine.dart';

class MachinesScreen extends StatefulWidget {
  const MachinesScreen({super.key});
  @override
  State<MachinesScreen> createState() => _MachinesScreenState();
}

class _MachinesScreenState extends State<MachinesScreen> {
  List<Machine> _machines = [];

  @override
  void initState() { super.initState(); _loadData(); }

  void _loadData() => setState(() => _machines = DbService.getMachines());

  void _addMachine() {
    final nameCtrl = TextEditingController();
    final balCtrl = TextEditingController();
    showDialog(context: context, builder: (c) => AlertDialog(
      backgroundColor: Colors.white,
      title: const Text('إضافة ماكينة'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'الاسم (فوري، أمان..)')),
        TextField(controller: balCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الرصيد الافتتاحي')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
        ElevatedButton(onPressed: () async {
          if (nameCtrl.text.isEmpty) return;
          await DbService.saveMachine(Machine(id: DateTime.now().millisecondsSinceEpoch.toString(), name: nameCtrl.text, balance: double.tryParse(balCtrl.text) ?? 0, totalCommission: 0));
          _loadData(); if (c.mounted) Navigator.pop(c);
        }, child: const Text('حفظ')),
      ],
    ));
  }

  // 🌟 شاشة العملية الجديدة (زي فوري)
  void _processOp(Machine m) {
    String selectedService = 'فودافون'; // الخدمة الافتراضية
    final numberCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final commCtrl = TextEditingController(text: '0');

    final services = [
      'فودافون', 'اتصالات', 'أورنج', 'وي', 
      'دفع فاتورة كهربا', 'شحن كارت كهربا', 'سحب كاش'
    ];

    showDialog(context: context, builder: (c) => StatefulBuilder(
      builder: (context, setSt) {
        double amount = double.tryParse(amountCtrl.text) ?? 0;
        double comm = double.tryParse(commCtrl.text) ?? 0;
        double total = amount + comm;

        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text('عملية جديدة - ${m.name}', style: const TextStyle(color: AppColors.primary, fontSize: 18)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String>(
                value: selectedService,
                decoration: const InputDecoration(labelText: 'الخدمة'),
                items: services.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                onChanged: (v) => setSt(() => selectedService = v!),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: numberCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'رقم الموبايل / رقم الخدمة'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'المبلغ'),
                onChanged: (v) => setSt(() {}), // عشان الإجمالي يتحدث
              ),
              const SizedBox(height: 12),
              TextField(
                controller: commCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'العمولة (الرسوم)'),
                onChanged: (v) => setSt(() {}), // عشان الإجمالي يتحدث
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(8)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('الإجمالي للعميل', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(NumberFormat.currency(symbol: 'ج', decimalDigits: 2).format(total), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                  ],
                ),
              )
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
            ElevatedButton(onPressed: () async {
              if (numberCtrl.text.isEmpty || amount <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('أدخل الرقم والمبلغ!')));
                return;
              }
              
              // تنفيذ العملية
              await DbService.addMachineOp(m.id, selectedService, numberCtrl.text, amount, comm);
              
              // طباعة الإيصال
              await PrinterService.printMachineReceipt(
                machineName: m.name,
                service: selectedService,
                number: numberCtrl.text,
                amount: amount,
                commission: comm,
              );

              _loadData(); 
              if (c.mounted) Navigator.pop(c);
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت العملية بنجاح ✅'), backgroundColor: AppColors.success));
            }, child: const Text('تأكيد وطباعة')),
          ],
        );
      },
    ));
  }

  void _recharge(Machine m) {
    final amtCtrl = TextEditingController();
    showDialog(context: context, builder: (c) => AlertDialog(
      backgroundColor: Colors.white,
      title: const Text('شحن رصيد المكنة'),
      content: TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
        ElevatedButton(onPressed: () async {
          await DbService.rechargeMachine(m.id, double.tryParse(amtCtrl.text) ?? 0);
          _loadData(); if (c.mounted) Navigator.pop(c);
        }, child: const Text('شحن')),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(symbol: 'ج', decimalDigits: 0);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('الدفع الإلكتروني (المكن)')),
      floatingActionButton: FloatingActionButton(backgroundColor: AppColors.primary, onPressed: _addMachine, child: const Icon(Icons.add, color: Colors.white)),
      body: _machines.isEmpty ? const Center(child: Text('لا يوجد مكن مضافة')) : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _machines.length,
        itemBuilder: (c, i) {
          final m = _machines[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
            child: Column(children: [
              Row(children: [
                CircleAvatar(backgroundColor: AppColors.background, child: const Icon(Icons.point_of_sale, color: AppColors.primary)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(m.name, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 16)),
                  Text('عمولات: ${fmt.format(m.totalCommission)}', style: const TextStyle(color: AppColors.success, fontSize: 12)),
                ])),
                Text(fmt.format(m.balance), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 18)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary), onPressed: () => _processOp(m), child: const Text('عملية جديدة', style: TextStyle(color: Colors.white)))),
                const SizedBox(width: 8),
                Expanded(child: OutlinedButton(style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.primary)), onPressed: () => _recharge(m), child: const Text('شحن رصيد', style: TextStyle(color: AppColors.primary)))),
              ])
            ]),
          );
        },
      ),
    );
  }
}
