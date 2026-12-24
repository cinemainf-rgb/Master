import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/printer_service.dart';
import '../../core/services/privacy_service.dart';
import '../../core/services/theme_service.dart';
import '../../data/models/machine.dart';
import 'machines_process_dialog.dart';
import 'machines_history_sheet.dart';
import 'machines_recharge_dialog.dart';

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
      backgroundColor: ThemeService.card(context),
      title: Text(LanguageService.tr('إضافة ماكينة', 'Add Machine'), style: TextStyle(color: ThemeService.text(context))),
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

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: PrivacyService.hide,
      builder: (context, hide, _) {
        final fmt = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0, locale: 'en_US');
        return Scaffold(
          backgroundColor: ThemeService.bg(context),
          appBar: AppBar(
            title: Text(LanguageService.tr('الدفع الإلكتروني', 'E-Payments'), style: TextStyle(color: ThemeService.text(context))),
            actions: [
              IconButton(
                icon: Icon(hide ? Icons.visibility_off : Icons.visibility, color: ThemeService.text(context)),
                onPressed: () => PrivacyService.toggle(),
              ),
              IconButton(
                icon: const Icon(Icons.history, color: AppColors.primary),
                tooltip: LanguageService.tr('سجل العمليات', 'Operations History'),
                onPressed: () => MachineHistorySheet.show(context: context, machines: _machines),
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
              ? Center(child: Text(LanguageService.tr('لا يوجد مكن مضافة', 'No machines added'), style: TextStyle(color: ThemeService.textLight(context))))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _machines.length,
                  itemBuilder: (c, i) {
                    final m = _machines[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: ThemeService.card(context), borderRadius: BorderRadius.circular(16), border: Border.all(color: ThemeService.border(context))),
                      child: Column(children: [
                        Row(children: [
                          CircleAvatar(backgroundColor: ThemeService.bg(context), child: const Icon(Icons.point_of_sale, color: AppColors.primary)),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(m.name, style: TextStyle(fontWeight: FontWeight.bold, color: ThemeService.text(context), fontSize: 16)),
                            Text('${LanguageService.tr('عمولات:', 'Commissions:')} ${hide ? '****' : fmt.format(m.totalCommission)}', style: const TextStyle(color: AppColors.success, fontSize: 12)),
                          ])),
                          Text(hide ? '****' : fmt.format(m.balance), style: TextStyle(color: ThemeService.text(context), fontWeight: FontWeight.bold, fontSize: 18)),
                        ]),
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(
                            flex: 3,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                              onPressed: () async {
                                final done = await MachineProcessDialog.show(
                                  context: context,
                                  machine: m,
                                  isPrinterConnected: _isPrinterConnected,
                                  onDone: _loadData,
                                );
                                if (done) _loadData();
                              },
                              child: Text(LanguageService.tr('عملية جديدة', 'New Operation'), style: const TextStyle(color: Colors.white)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: AppColors.primary),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              onPressed: () async {
                                final done = await MachineRechargeDialog.show(
                                  context: context,
                                  machine: m,
                                  onDone: _loadData,
                                );
                                if (done) _loadData();
                              },
                              icon: const Icon(Icons.add_card, color: AppColors.primary, size: 18),
                              label: Text(LanguageService.tr('شحن', 'Recharge'), style: const TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ])
                      ]),
                    );
                  },
                ),
        );
      },
    );
  }
}
