import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/printer_service.dart';
import '../../core/services/theme_service.dart';
import '../../data/models/machine.dart';

class MachineProcessDialog {
  static Future<bool> show({
    required BuildContext context,
    required Machine machine,
    required bool isPrinterConnected,
    required VoidCallback onDone,
  }) async {
    String selectedService = LanguageService.tr('فودافون', '【entity-Vodafone¦canonical_name=Vodafone】');
    String paymentMethod = LanguageService.tr('كاش', 'Cash');
    String? selectedWalletId;
    String? selectedCustomerId;

    final numberCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final commCtrl = TextEditingController();

    // ═══════ Services ═══════
    final telecomServices = [
      LanguageService.tr('فودافون', '【entity-Vodafone¦canonical_name=Vodafone】'),
      LanguageService.tr('اتصالات', 'Etisalat'),
      LanguageService.tr('أورنج', 'Orange'),
      LanguageService.tr('وي', 'WE'),
    ];

    final billsServices = [
      LanguageService.tr('فاتورة كهرباء', 'Electricity Bill'),
      LanguageService.tr('فاتورة مياه', 'Water Bill'),
      LanguageService.tr('فاتورة غاز', 'Gas Bill'),
      LanguageService.tr('فاتورة إنترنت منزلي', 'Home Internet Bill'),
      LanguageService.tr('فاتورة خط أرضي', 'Landline Bill'),
      LanguageService.tr('فواتير موبايل', 'Mobile Bills'),
    ];

    final otherServices = [
      LanguageService.tr('شحن كروت', 'Card Recharge'),
      LanguageService.tr('سحب كاش', 'Cash Withdrawal'),
      LanguageService.tr('شحن كروت كهرباء', 'Electricity Card Recharge'),
    ];

    final allServices = [
      ...telecomServices,
      ...billsServices,
      ...otherServices,
    ];

    final wallets = DbService.getWallets();
    final customers = DbService.getCustomers();
    bool done = false;

    await showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (context, setSt) {
          double netAmount = double.tryParse(amountCtrl.text) ?? 0;
          double comm = double.tryParse(commCtrl.text) ?? 0;
          bool isTelecom = telecomServices.contains(selectedService);
          double grossAmount =
              isTelecom ? (netAmount + (netAmount * 0.43)) : netAmount;
          double total = grossAmount + comm;

          return AlertDialog(
            backgroundColor: ThemeService.surface(context),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.point_of_sale_rounded,
                      color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        LanguageService.tr('عملية جديدة', 'New Operation'),
                        style: TextStyle(
                          color: ThemeService.text(context),
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        machine.name,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ═══════ Service dropdown ═══════
                  DropdownButtonFormField<String>(
                    value: selectedService,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: LanguageService.tr('الخدمة', 'Service'),
                      prefixIcon: const Icon(Icons.list_alt_rounded,
                          color: AppColors.primary, size: 20),
                    ),
                    items: allServices
                        .map((s) =>
                            DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) => setSt(() => selectedService = v!),
                  ),
                  const SizedBox(height: 12),

                  // ═══════ Number field ═══════
                  TextField(
                    controller: numberCtrl,
                    keyboardType: TextInputType.phone,
                    style: TextStyle(
                        color: ThemeService.text(context), fontSize: 14),
                    decoration: InputDecoration(
                      labelText: isTelecom
                          ? LanguageService.tr(
                              'رقم الموبايل', 'Mobile Number')
                          : LanguageService.tr(
                              'رقم الخدمة / الفاتورة', 'Service/Bill Number'),
                      prefixIcon: const Icon(Icons.numbers_rounded,
                          color: AppColors.primary, size: 20),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ═══════ Amount field ═══════
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    style: TextStyle(
                        color: ThemeService.text(context), fontSize: 14),
                    decoration: InputDecoration(
                      labelText: isTelecom
                          ? LanguageService.tr(
                              'المبلغ الصافي (مثلاً 100)', 'Net Amount (e.g. 100)')
                          : LanguageService.tr(
                              'المبلغ المخصوم', 'Deducted Amount'),
                      prefixIcon: const Icon(Icons.attach_money_rounded,
                          color: AppColors.primary, size: 20),
                    ),
                    onChanged: (v) => setSt(() {}),
                  ),

                  // ═══════ Tax (telecom only) ═══════
                  if (isTelecom && netAmount > 0) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: AppColors.warning.withOpacity(0.4)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.info_outline_rounded,
                                  color: AppColors.warning, size: 14),
                              const SizedBox(width: 5),
                              Text(
                                LanguageService.tr(
                                    'الضريبة والرسوم (43%):',
                                    'Tax & Fees (43%):'),
                                style: const TextStyle(
                                  color: AppColors.warning,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            NumberFormat.currency(
                              symbol: LanguageService.tr('ج', 'EGP'),
                              locale: 'en_US',
                            ).format(grossAmount - netAmount),
                            style: const TextStyle(
                              color: AppColors.warning,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),

                  // ═══════ Commission ═══════
                  TextField(
                    controller: commCtrl,
                    keyboardType: TextInputType.number,
                    style: TextStyle(
                        color: ThemeService.text(context), fontSize: 14),
                    decoration: InputDecoration(
                      labelText: LanguageService.tr(
                          'العمولة (الربح) - قابلة للتعديل',
                          'Commission (Profit) - editable'),
                      prefixIcon: const Icon(Icons.trending_up_rounded,
                          color: AppColors.success, size: 20),
                    ),
                    onChanged: (v) => setSt(() {}),
                  ),
                  const SizedBox(height: 12),

                  // ═══════ Payment method ═══════
                  DropdownButtonFormField<String>(
                    value: paymentMethod,
                    decoration: InputDecoration(
                      labelText:
                          LanguageService.tr('طريقة الدفع', 'Payment Method'),
                      prefixIcon: const Icon(Icons.payment_rounded,
                          color: AppColors.primary, size: 20),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: LanguageService.tr('كاش', 'Cash'),
                        child: Text(LanguageService.tr('كاش', 'Cash')),
                      ),
                      DropdownMenuItem(
                        value: LanguageService.tr('محفظة', 'Wallet'),
                        child: Text(LanguageService.tr('محفظة', 'Wallet')),
                      ),
                      DropdownMenuItem(
                        value: LanguageService.tr('أجل', 'Credit'),
                        child: Text(LanguageService.tr('أجل', 'Credit')),
                      ),
                    ],
                    onChanged: (v) => setSt(() => paymentMethod = v!),
                  ),

                  if (paymentMethod == LanguageService.tr('محفظة', 'Wallet')) ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: selectedWalletId,
                      decoration: InputDecoration(
                        labelText: LanguageService.tr(
                            'اختر المحفظة', 'Select Wallet'),
                      ),
                      items: wallets
                          .map((w) =>
                              DropdownMenuItem(value: w.id, child: Text(w.name)))
                          .toList(),
                      onChanged: (v) => setSt(() => selectedWalletId = v),
                    ),
                  ],
                  if (paymentMethod == LanguageService.tr('أجل', 'Credit')) ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: selectedCustomerId,
                      decoration: InputDecoration(
                        labelText: LanguageService.tr(
                            'اختر العميل', 'Select Customer'),
                      ),
                      items: customers
                          .map((cu) =>
                              DropdownMenuItem(value: cu.id, child: Text(cu.name)))
                          .toList(),
                      onChanged: (v) => setSt(() => selectedCustomerId = v),
                    ),
                  ],

                  // ═══════ Total box ═══════
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF14C8B8), Color(0xFF0A8E82)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          LanguageService.tr('الإجمالي المطلوب', 'Total Due'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Colors.white70,
                            fontSize: 12.5,
                          ),
                        ),
                        Text(
                          NumberFormat.currency(
                            symbol: LanguageService.tr('ج', 'EGP'),
                            decimalDigits: 2,
                            locale: 'en_US',
                          ).format(total),
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            fontSize: 17,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: Text(LanguageService.tr('إلغاء', 'Cancel')),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  if (numberCtrl.text.isEmpty || netAmount <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(LanguageService.tr(
                          'أدخل الرقم والمبلغ!', 'Enter number and amount!')),
                      backgroundColor: AppColors.error,
                    ));
                    return;
                  }
                  if (paymentMethod == LanguageService.tr('محفظة', 'Wallet') &&
                      selectedWalletId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(LanguageService.tr(
                          'اختر المحفظة!', 'Select wallet!')),
                      backgroundColor: AppColors.error,
                    ));
                    return;
                  }
                  if (paymentMethod == LanguageService.tr('أجل', 'Credit') &&
                      selectedCustomerId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(LanguageService.tr(
                          'اختر العميل!', 'Select customer!')),
                      backgroundColor: AppColors.error,
                    ));
                    return;
                  }

                  final err = await DbService.addMachineOp(
                    machine.id,
                    selectedService,
                    numberCtrl.text,
                    grossAmount,
                    comm,
                    paymentMethod,
                    selectedWalletId,
                    selectedCustomerId,
                  );
                  if (err != null) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(err),
                        backgroundColor: AppColors.error,
                      ));
                    }
                    return;
                  }

                  if (isPrinterConnected) {
                    await PrinterService.printMachineReceipt(
                      machineName: machine.name,
                      service: selectedService,
                      number: numberCtrl.text,
                      amount: grossAmount,
                      commission: comm,
                      paymentMethod: paymentMethod,
                    );
                  }

                  done = true;
                  onDone();
                  if (c.mounted) Navigator.pop(c);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(LanguageService.tr(
                          'تمت العملية بنجاح', 'Operation completed')),
                      backgroundColor: AppColors.success,
                      behavior: SnackBarBehavior.floating,
                      margin: const EdgeInsets.all(16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ));
                  }
                },
                icon: const Icon(Icons.check_rounded, size: 18),
                label: Text(LanguageService.tr('تأكيد وطباعة', 'Confirm & Print')),
              ),
            ],
          );
        },
      ),
    );
    return done;
  }
}
