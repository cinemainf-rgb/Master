import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/printer_service.dart';
import '../../core/services/theme_service.dart';
import '../../data/models/machine.dart';

class MachineHistorySheet {
  static Future<void> show({required BuildContext context, required List<Machine> machines}) async {
    final ops = DbService.getMachineOps().reversed.toList();
    final fmt = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0, locale: 'en_US');

    await showModalBottomSheet(
      context: context,
      backgroundColor: ThemeService.bg(context),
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
                  Text(LanguageService.tr('سجل عمليات المكن', 'Machines Operations'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: ThemeService.text(context))),
                  const Spacer(),
                  IconButton(icon: Icon(Icons.close, color: ThemeService.text(context)), onPressed: () => Navigator.pop(c)),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ops.isEmpty
                  ? Center(child: Text(LanguageService.tr('لا يوجد عمليات مسجلة', 'No operations recorded'), style: TextStyle(color: ThemeService.textLight(context))))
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
                            color: ThemeService.card(context),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: ThemeService.border(context)),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(backgroundColor: AppColors.primary.withOpacity(0.1), child: const Icon(Icons.point_of_sale, color: AppColors.primary)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${op.service} - $machineName', style: TextStyle(fontWeight: FontWeight.bold, color: ThemeService.text(context))),
                                    Text('${LanguageService.tr('رقم:', 'Number:')} ${op.number}', style: TextStyle(color: ThemeService.textLight(context), fontSize: 12)),
                                    Text('${LanguageService.tr('المبلغ:', 'Amount:')} ${fmt.format(op.amount)} | ${LanguageService.tr('العمولة:', 'Fee:')} ${fmt.format(op.commission)}', style: TextStyle(color: ThemeService.textLight(context), fontSize: 12)),
                                    Text(op.date, style: TextStyle(color: ThemeService.textLight(context), fontSize: 11)),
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
}
