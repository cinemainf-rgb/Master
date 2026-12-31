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
      _snack(
          LanguageService.tr('تم الاتصال بالطابعة', 'Printer connected'),
          isError: false);
    } else {
      _snack(LanguageService.tr('فشل الاتصال', 'Connection failed'),
          isError: true);
    }
  }

  void _snack(String msg, {required bool isError}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w700)),
      backgroundColor: isError ? AppColors.error : AppColors.success,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  void _addMachine() {
    final nameCtrl = TextEditingController();
    final balCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: ThemeService.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add_rounded,
                  color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 10),
            Text(
              LanguageService.tr('إضافة ماكينة', 'Add Machine'),
              style: TextStyle(
                color: ThemeService.text(context),
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              style: TextStyle(
                  color: ThemeService.text(context), fontSize: 14),
              decoration: InputDecoration(
                labelText: LanguageService.tr(
                    'الاسم (فوري، أمان..)', 'Name (Fawry, Aman..)'),
                prefixIcon: const Icon(Icons.point_of_sale_rounded,
                    color: AppColors.primary, size: 20),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: balCtrl,
              keyboardType: TextInputType.number,
              style: TextStyle(
                  color: ThemeService.text(context), fontSize: 14),
              decoration: InputDecoration(
                labelText: LanguageService.tr(
                    'الرصيد الافتتاحي', 'Opening Balance'),
                prefixIcon: const Icon(Icons.attach_money_rounded,
                    color: AppColors.primary, size: 20),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(LanguageService.tr('إلغاء', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.isEmpty) return;
              await DbService.saveMachine(Machine(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                name: nameCtrl.text,
                balance: double.tryParse(balCtrl.text) ?? 0,
                totalCommission: 0,
              ));
              _loadData();
              if (c.mounted) Navigator.pop(c);
            },
            child: Text(LanguageService.tr('حفظ', 'Save')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: PrivacyService.hide,
      builder: (context, hide, _) {
        final fmt = NumberFormat.currency(
          symbol: LanguageService.tr('ج', 'EGP'),
          decimalDigits: 0,
          locale: 'en_US',
        );
        final totalBalance =
            _machines.fold<double>(0.0, (sum, m) => sum + m.balance);
        final totalCommission = _machines.fold<double>(
            0.0, (sum, m) => sum + m.totalCommission);

        return Scaffold(
          backgroundColor: ThemeService.bg(context),
          appBar: AppBar(
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.point_of_sale_rounded,
                      color: AppColors.warning, size: 20),
                ),
                const SizedBox(width: 10),
                Text(
                  LanguageService.tr(
                      'الدفع الإلكتروني', 'E-Payments'),
                  style: TextStyle(
                    color: ThemeService.text(context),
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ],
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
              IconButton(
                icon: const Icon(Icons.history_rounded,
                    color: AppColors.primary),
                tooltip:
                    LanguageService.tr('سجل العمليات', 'Operations History'),
                onPressed: () =>
                    MachineHistorySheet.show(context: context, machines: _machines),
              ),
              IconButton(
                icon: Icon(
                  Icons.bluetooth_rounded,
                  color: _isPrinterConnected
                      ? AppColors.success
                      : AppColors.error,
                ),
                tooltip: _isPrinterConnected
                    ? LanguageService.tr('الطابعة متصلة', 'Connected')
                    : LanguageService.tr('توصيل الطابعة', 'Connect Printer'),
                onPressed: _connectPrinter,
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: _addMachine,
            child: const Icon(Icons.add_rounded),
          ),
          body: Column(
            children: [
              if (_machines.isNotEmpty)
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFF59E0B), Color(0xFF92400E)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.warning.withOpacity(0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  LanguageService.tr(
                                      'إجمالي أرصدة المكن',
                                      'Total Machines Balance'),
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  hide ? '****' : fmt.format(totalBalance),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  '${_machines.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  LanguageService.tr('ماكينة', 'machines'),
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.trending_up_rounded,
                                    color: Colors.white, size: 14),
                                const SizedBox(width: 6),
                                Text(
                                  LanguageService.tr(
                                      'إجمالي العمولات', 'Total Commissions'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              hide ? '****' : fmt.format(totalCommission),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: _machines.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.point_of_sale_outlined,
                              size: 64,
                              color: ThemeService.textMuted(context)
                                  .withOpacity(0.5),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              LanguageService.tr(
                                  'لا يوجد مكن مضافة', 'No machines added'),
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
                        itemCount: _machines.length,
                        itemBuilder: (c, i) {
                          final m = _machines[i];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: ThemeService.surface(context),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: ThemeService.border(context)),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 46,
                                      height: 46,
                                      decoration: BoxDecoration(
                                        color: AppColors.warning
                                            .withOpacity(0.14),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.point_of_sale_rounded,
                                        color: AppColors.warning,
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
                                            m.name,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color:
                                                  ThemeService.text(context),
                                              fontSize: 14.5,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.trending_up_rounded,
                                                color: AppColors.success,
                                                size: 12,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                '${LanguageService.tr('عمولات:', 'Commissions:')} ${hide ? '****' : fmt.format(m.totalCommission)}',
                                                style: const TextStyle(
                                                  color: AppColors.success,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      hide ? '****' : fmt.format(m.balance),
                                      style: TextStyle(
                                        color: ThemeService.text(context),
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: ElevatedButton.icon(
                                        onPressed: () async {
                                          final done =
                                              await MachineProcessDialog.show(
                                            context: context,
                                            machine: m,
                                            isPrinterConnected:
                                                _isPrinterConnected,
                                            onDone: _loadData,
                                          );
                                          if (done) _loadData();
                                        },
                                        icon: const Icon(
                                            Icons.add_circle_rounded,
                                            size: 18,
                                            color: Colors.white),
                                        label: Text(
                                          LanguageService.tr(
                                              'عملية جديدة', 'New Operation'),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      flex: 2,
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          side: const BorderSide(
                                              color: AppColors.primary),
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 12),
                                        ),
                                        onPressed: () async {
                                          final done =
                                              await MachineRechargeDialog
                                                  .show(
                                            context: context,
                                            machine: m,
                                            onDone: _loadData,
                                          );
                                          if (done) _loadData();
                                        },
                                        icon: const Icon(
                                            Icons.add_card_rounded,
                                            color: AppColors.primary,
                                            size: 16),
                                        label: Text(
                                          LanguageService.tr(
                                              'شحن', 'Recharge'),
                                          style: const TextStyle(
                                            color: AppColors.primary,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                          ),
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
