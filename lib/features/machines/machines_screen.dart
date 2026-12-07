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
  bool _isPrinterConnected = false;

  @override
  void initState() { 
    super.initState(); 
    _loadData(); 
    setState(() => _isPrinterConnected = PrinterService.isConnected);
  }

  void _loadData() => setState(() => _machines = DbService.getMachines());

  Future<void> _connectPrinter() async {
    bool ok = await PrinterService.pickAndConnect();
    if (ok) {
      setState(() => _isPrinterConnected = true);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم الاتصال بالطابعة ✅'), backgroundColor: AppColors.success));
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فشل الاتصال بالطابعة ❌'), backgroundColor: AppColors.error));
    }
  }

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

  // 🌟 شاشة العملية (فودافون، اتصالات، أورنج، وي)
  void _processOp(Machine m) {
    String selectedService = 'فودافون'; 
    final numberCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final commCtrl = TextEditingController(text: '7'); // عمولة افتراضية 7 جنيه
    double taxRate = 0.43; // 43% ضرائب اتصالات مصر

    final telecomServices = ['فودافون', 'اتصالات', 'أورنج', 'وي'];
    final otherServices = ['دفع فاتورة كهربا', 'شحن كارت كهربا', 'سحب كاش'];
    final allServices = [...telecomServices, ...otherServices];

    showDialog(context: context, builder: (c) => StatefulBuilder(
      builder: (context, setSt) {
        double netAmount = double.tryParse(amountCtrl.text) ?? 0;
        double comm = double.tryParse(commCtrl.text) ?? 0;
        
        // لو الخدمة اتصالات، بنحسب الضرائب
        bool isTelecom = telecomServices.contains(selectedService);
        double grossAmount = isTelecom ? (netAmount + (netAmount * taxRate)) : netAmount;
        double total = grossAmount + comm;

        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text('عملية - ${m.name}', style: const TextStyle(color: AppColors.primary, fontSize: 18)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String>(
                value: selectedService,
                decoration: const InputDecoration(labelText: 'الخدمة'),
                items: allServices.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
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
                decoration: InputDecoration(labelText: isTelecom ? 'المبلغ الصافي (مثلاً 100)' : 'المبلغ'),
                onChanged: (v) => setSt(() {}),
              ),
              const SizedBox(height: 12),
              if (isTelecom)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('الضريبة والرسوم:', style: TextStyle(color: Colors.grey)),
                      Text(NumberFormat.currency(symbol: 'ج').format(grossAmount - netAmount), style: const TextStyle(color: AppColors.error)),
                    ],
                  ),
                ),
              TextField(
                controller: commCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'العمولة (الربح)'),
                onChanged: (v) => setSt(() {}),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(8)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('الإجمالي المطلوب', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(NumberFormat.currency(symbol: 'ج', decimalDigits: 2).format(total), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 18)),
                  ],
                ),
              )
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
            ElevatedButton(onPressed: () async {
              if (numberCtrl.text.isEmpty || netAmount <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('أدخل الرقم والمبلغ!')));
                return;
              }
              
              if (!_isPrinterConnected) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الطابعة غير متصلة! العملية ستتم بدون طباعة.'), backgroundColor: AppColors.warning));
              }

              // تنفيذ العملية (بنسجل المبلغ الصافي مش الضريبة)
              await DbService.addMachineOp(m.id, selectedService, numberCtrl.text, netAmount, comm);
              
              // طباعة الإيصال
              if (_isPrinterConnected) {
                await PrinterService.printMachineReceipt(
                  machineName: m.name,
                  service: selectedService,
                  number: numberCtrl.text,
                  amount: grossAmount, // بنطبع الإجمالي اللي العميل دفعه
                  commission: comm,
                );
              }

              _loadData(); 
              if (c.mounted) Navigator.pop(c);
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت العملية ✅'), backgroundColor: AppColors.success));
            }, child: const Text('تأكيد وطباعة')),
          ],
        );
      },
    ));
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(symbol: 'ج', decimalDigits: 0);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('الدفع الإلكتروني'),
        actions: [
          TextButton.icon(
            onPressed: _connectPrinter,
            icon: Icon(Icons.bluetooth, color: _isPrinterConnected ? AppColors.success : AppColors.error),
            label: Text(_isPrinterConnected ? 'الطابعة متصلة' : 'توصيل الطابعة', style: TextStyle(color: _isPrinterConnected ? AppColors.success : AppColors.error)),
          )
        ],
      ),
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
              ])
            ]),
          );
        },
      ),
    );
  }
}
