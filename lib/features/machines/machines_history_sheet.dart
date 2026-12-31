import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/printer_service.dart';
import '../../core/services/theme_service.dart';
import '../../data/models/machine.dart';

class MachineHistorySheet {
  static Future<void> show({
    required BuildContext context,
    required List<Machine> machines,
  }) async {
    final ops = DbService.getMachineOps().reversed.toList();
    final fmt = NumberFormat.currency(
      symbol: LanguageService.tr('ج', 'EGP'),
      decimalDigits: 0,
      locale: 'en_US',
    );

    await showModalBottomSheet(
      context: context,
      backgroundColor: ThemeService.bg(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (c) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.8,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: ThemeService.border(context),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.14),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.history_rounded,
                        color: AppColors.primary, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      LanguageService.tr(
                          'سجل عمليات المكن', 'Machines Operations'),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: ThemeService.text(context),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${ops.length}',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: Icon(Icons.close_rounded,
                        color: ThemeService.textMuted(context)),
                    onPressed: () => Navigator.pop(c),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ops.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 64,
                              color: ThemeService.textMuted(context)
                                  .withOpacity(0.5),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              LanguageService.tr('لا يوجد عمليات مسجلة',
                                  'No operations recorded'),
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
                        itemCount: ops.length,
                        itemBuilder: (context, i) {
                          final op = ops[i];
                          final machine = machines
                              .where((m) => m.id == op.machineId)
                              .toList();
                          final machineName = machine.isNotEmpty
                              ? machine.first.name
                              : LanguageService.tr(
                                  'غير معروف', 'Unknown');
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: ThemeService.surface(context),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: ThemeService.border(context)),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: AppColors.primary
                                            .withOpacity(0.14),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.point_of_sale_rounded,
                                        color: AppColors.primary,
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
                                            op.service,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color:
                                                  ThemeService.text(context),
                                              fontSize: 13.5,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '$machineName • ${op.number}',
                                            style: TextStyle(
                                              color: ThemeService.textMuted(
                                                  context),
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            op.date,
                                            style: TextStyle(
                                              color: ThemeService.textMuted(
                                                  context),
                                              fontSize: 10.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.print_rounded,
                                          color: AppColors.primary, size: 22),
                                      tooltip: LanguageService.tr(
                                          'إعادة طباعة', 'Reprint'),
                                      onPressed: () async {
                                        await PrinterService
                                            .printMachineReceipt(
                                          machineName: machineName,
                                          service: op.service,
                                          number: op.number,
                                          amount: op.amount,
                                          commission: op.commission,
                                          paymentMethod: '',
                                        );
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(SnackBar(
                                            content: Text(LanguageService.tr(
                                                'تم إرسال الإيصال للطابعة',
                                                'Receipt sent to printer')),
                                            backgroundColor:
                                                AppColors.success,
                                            behavior:
                                                SnackBarBehavior.floating,
                                            margin:
                                                const EdgeInsets.all(16),
                                            shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                        12)),
                                          ));
                                        }
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: ThemeService.bg(context),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceAround,
                                    children: [
                                      _infoColumn(
                                        context,
                                        LanguageService.tr(
                                            'المبلغ', 'Amount'),
                                        fmt.format(op.amount),
                                        AppColors.info,
                                      ),
                                      Container(
                                        width: 1,
                                        height: 30,
                                        color: ThemeService.border(context),
                                      ),
                                      _infoColumn(
                                        context,
                                        LanguageService.tr(
                                            'العمولة', 'Commission'),
                                        fmt.format(op.commission),
                                        AppColors.success,
                                      ),
                                      Container(
                                        width: 1,
                                        height: 30,
                                        color: ThemeService.border(context),
                                      ),
                                      _infoColumn(
                                        context,
                                        LanguageService.tr(
                                            'الإجمالي', 'Total'),
                                        fmt.format(
                                            op.amount + op.commission),
                                        AppColors.primary,
                                      ),
                                    ],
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
  }

  static Widget _infoColumn(
      BuildContext context, String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: ThemeService.textMuted(context),
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 13,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}
