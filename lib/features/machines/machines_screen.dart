import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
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
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('تم الاتصال بالطابعة ✅', 'Printer connected ✅')), backgroundColor: AppColors.success));
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('فشل الاتصال ❌', 'Connection failed ❌')), backgroundColor: AppColors.error));
    }
  }

  void _addMachine() {
    final nameCtrl = TextEditingController();
    final balCtrl = TextEditingController();
    showDialog(context: context, builder: (c) => AlertDialog(
      backgroundColor: Colors.white,
      title: Text(LanguageService.tr('إضافة ماكينة', 'Add Machine')),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nameCtrl, decoration: InputDecoration(labelText: LanguageService.tr('الاسم (فوري، أمان..)', 'Name (Fawry, Aman..)'))),
        TextField(controller: balCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: LanguageService.tr('الرصيد الافتتاحي', 'Opening Balance'))),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(LanguageService.tr('إلغاء', 'Cancel'))),
        ElevatedButton(onPressed: () async {
          if (nameCtrl.text.isEmpty) return;
          await DbService.saveMachine(Machine(id: DateTime.now().millisecondsSinceEpoch.toString(), name: nameCtrl.text, balance: double.tryParse(balCtrl.text) ?? 0, totalCommission: 0));
          _loadData();
          if (c.mounted) Navigator.pop(c);
        }, child: Text(LanguageService.tr('حفظ', 'Save'))),
      ],
    ));
  }

  void _processOp(Machine m) {
    String selectedService = LanguageService.tr('فودافون', 'Vodafone');
    String paymentMethod = LanguageService.tr('كاش', 'Cash');
    String? selectedWalletId;
    String? selectedCustomerId;

    final numberCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final commCtrl = TextEditingController();

    final telecomServices = [
      LanguageService.tr('فودافون', 'Vodafone'),
      LanguageService.tr('اتصالات', 'Etisalat'),
      LanguageService.tr('أورنج', 'Orange'),
      LanguageService.tr('وي', 'WE')
    ];
    final otherServices = [
      LanguageService.tr('فاتورة إنترنت منزلي', 'Home Internet Bill'),
      LanguageService.tr('فاتورة خط أرضي', 'Landline Bill'),
      LanguageService.tr('فواتير موبايل', 'Mobile Bills'),
      LanguageService.tr('شحن كروت', 'Card Recharge'),
      LanguageService.tr('سحب كاش', 'Cash Withdrawal')
    ];
    final allServices = [...telecomServices, ...otherServices];

    final wallets = DbService.getWallets();
    final customers = DbService.getCustomers();

    showDialog(context: context, builder: (c) => StatefulBuilder(
      builder: (context, setSt) {
        double netAmount = double.tryParse(amountCtrl.text) ?? 0;
        double comm = double.tryParse(commCtrl.text) ?? 0;

        bool isTelecom = telecomServices.contains(selectedService);
        double grossAmount = isTelecom ? (netAmount + (netAmount * 0.43)) : netAmount;
        double total = grossAmount + comm;

        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text('${LanguageService.tr('عملية', 'Operation')} - ${m.name}', style: const TextStyle(color: AppColors.primary, fontSize: 18)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String>(
                value: selectedService,
                decoration: InputDecoration(labelText: LanguageService.tr('الخدمة', 'Service')),
                items: allServices.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                onChanged: (v) => setSt(() => selectedService = v!),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: numberCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(labelText: isTelecom ? LanguageService.tr('رقم الموبايل', 'Mobile Number') : LanguageService.tr('رقم الخدمة / الفاتورة', 'Service/Bill Number')),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: isTelecom ? LanguageService.tr('المبلغ الصافي (مثلاً 100)', 'Net Amount (e.g. 100)') : LanguageService.tr('المبلغ المخصوم', 'Deducted Amount')),
                onChanged: (v) => setSt(() {}),
              ),
              const SizedBox(height: 12),
              if (isTelecom)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(LanguageService.tr('الضريبة والرسوم (43%):', 'Tax & Fees (43%):'), style: const TextStyle(color: Colors.grey)),
                      Text(NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP')).format(grossAmount - netAmount), style: const TextStyle(color: AppColors.error)),
                    ],
                  ),
                ),
              TextField(
                controller: commCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: LanguageService.tr('العمولة (الربح) - قابلة للتعديل', 'Commission (Profit) - editable')),
                onChanged: (v) => setSt(() {}),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: paymentMethod,
                decoration: InputDecoration(labelText: LanguageService.tr('طريقة الدفع', 'Payment Method')),
                items: [
                  DropdownMenuItem(value: LanguageService.tr('كاش', 'Cash'), child: Text(LanguageService.tr('كاش', 'Cash'))),
                  DropdownMenuItem(value: LanguageService.tr('محفظة', 'Wallet'), child: Text(LanguageService.tr('محفظة', 'Wallet'))),
                  DropdownMenuItem(value: LanguageService.tr('أجل', 'Credit'), child: Text(LanguageService.tr('أجل', 'Credit'))),
                ],
                onChanged: (v) => setSt(() => paymentMethod = v!),
              ),
              const SizedBox(height: 12),
              if (paymentMethod == LanguageService.tr('محفظة', 'Wallet'))
                DropdownButtonFormField<String>(
                  value: selectedWalletId,
                  decoration: InputDecoration(labelText: LanguageService.tr('اختر المحفظة', 'Select Wallet')),
                  items: wallets.map((w) => DropdownMenuItem(value: w.id, child: Text(w.name))).toList(),
                  onChanged: (v) => setSt(() => selectedWalletId = v),
                ),
              if (paymentMethod == LanguageService.tr('أجل', 'Credit'))
                DropdownButtonFormField<String>(
                  value: selectedCustomerId,
                  decoration: InputDecoration(labelText: LanguageService.tr('اختر العميل', 'Select Customer')),
                  items: customers.map((cu) => DropdownMenuItem(value: cu.id, child: Text(cu.name))).toList(),
                  onChanged: (v) => setSt(() => selectedCustomerId = v),
                ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(8)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(LanguageService.tr('الإجمالي المطلوب', 'Total Due'), style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 2).format(total), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 18)),
                  ],
                ),
              )
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: Text(LanguageService.tr('إلغاء', 'Cancel'))),
            ElevatedButton(onPressed: () async {
              if (numberCtrl.text.isEmpty || netAmount <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('أدخل الرقم والمبلغ!', 'Enter number and amount!'))));
                return;
              }
              if (paymentMethod == LanguageService.tr('محفظة', 'Wallet') && selectedWalletId == null) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('اختر المحفظة!', 'Select wallet!'))));
                return;
              }
              if (paymentMethod == LanguageService.tr('أجل', 'Credit') && selectedCustomerId == null) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('اختر العميل!', 'Select customer!'))));
                return;
              }

              final err = await DbService.addMachineOp(m.id, selectedService, numberCtrl.text, grossAmount, comm, paymentMethod, selectedWalletId, selectedCustomerId);
              if (err != null) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: AppColors.error));
                return;
              }

              if (_isPrinterConnected) {
                await PrinterService.printMachineReceipt(
                  machineName: m.name,
                  service: selectedService,
                  number: numberCtrl.text,
                  amount: grossAmount,
                  commission: comm,
                  paymentMethod: paymentMethod,
                );
              }

              _loadData();
              if (c.mounted) Navigator.pop(c);
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('تمت العملية ✅', 'Operation completed ✅')), backgroundColor: AppColors.success));
            }, child: Text(LanguageService.tr('تأكيد وطباعة', 'Confirm & Print'))),
          ],
        );
      },
    ));
  }

  void _showHistory() {
    final ops = DbService.getMachineOps().reversed.toList();
    final machines = _machines;
    final fmt = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0);

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.75,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(LanguageService.tr('سجل عمليات المكن', 'Machines Operations'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary)),
                  const Spacer(),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(c)),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ops.isEmpty
                  ? Center(child: Text(LanguageService.tr('لا يوجد عمليات مسجلة', 'No operations recorded'), style: const TextStyle(color: AppColors.textLight)))
                  : ListView.builder(
                      itemCount: ops.length,
                      itemBuilder: (context, i) {
                        final op = ops[i];
                        final machine = machines.where((m) => m.id == op.machineId).toList();
                        final machineName = machine.isNotEmpty ? machine.first.name : LanguageService.tr('غير معروف', 'Unknown');
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.black12),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: AppColors.primary.withOpacity(0.1),
                                child: const Icon(Icons.point_of_sale, color: AppColors.primary),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${op.service} - $machineName', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                                    Text('${LanguageService.tr('رقم:', 'Number:')} ${op.number}', style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
                                    Text('${LanguageService.tr('المبلغ:', 'Amount:')} ${fmt.format(op.amount)} | ${LanguageService.tr('العمولة:', 'Fee:')} ${fmt.format(op.commission)}', style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
                                    Text(op.date, style: const TextStyle(color: AppColors.textLight, fontSize: 11)),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.print, color: AppColors.primary),
                                tooltip: LanguageService.tr('إعادة طباعة', 'Reprint'),
                                onPressed: () async {
                                  await PrinterService.printMachineReceipt(
                                    machineName: machineName,
                                    service: op.service,
                                    number: op.number,
                                    amount: op.amount,
                                    commission: op.commission,
                                    paymentMethod: '',
                                  );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('تم إرسال الإيصال للطابعة ✅', 'Receipt sent to printer ✅')), backgroundColor: AppColors.success));
                                  }
                                },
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

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(LanguageService.tr('الدفع الإلكتروني', 'E-Payments')),
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: AppColors.primary),
            tooltip: LanguageService.tr('سجل العمليات', 'Operations History'),
            onPressed: _showHistory,
          ),
          TextButton.icon(
            onPressed: _connectPrinter,
            icon: Icon(Icons.bluetooth, color: _isPrinterConnected ? AppColors.success : AppColors.error),
            label: Text(_isPrinterConnected ? LanguageService.tr('الطابعة متصلة', 'Connected') : LanguageService.tr('توصيل الطابعة', 'Connect Printer'), style: TextStyle(color: _isPrinterConnected ? AppColors.success : AppColors.error)),
          )
        ],
      ),
      floatingActionButton: FloatingActionButton(backgroundColor: AppColors.primary, onPressed: _addMachine, child: const Icon(Icons.add, color: Colors.white)),
      body: _machines.isEmpty
          ? Center(child: Text(LanguageService.tr('لا يوجد مكن مضافة', 'No machines added')))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _machines.length,
              itemBuilder: (c, i) {
                final m = _machines[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
                  child: Column(children: [
                    Row(children: [
                      CircleAvatar(backgroundColor: AppColors.background, child: const Icon(Icons.point_of_sale, color: AppColors.primary)),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(m.name, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 16)),
                        Text('${LanguageService.tr('عمولات:', 'Commissions:')} ${fmt.format(m.totalCommission)}', style: const TextStyle(color: AppColors.success, fontSize: 12)),
                      ])),
                      Text(fmt.format(m.balance), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 18)),
                    ]),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary), onPressed: () => _processOp(m), child: Text(LanguageService.tr('عملية جديدة', 'New Operation'), style: const TextStyle(color: Colors.white)))),
                    ])
                  ]),
                );
              },
            ),
    );
  }
}
