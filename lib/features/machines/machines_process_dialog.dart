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
    bool done = false;

    await showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (context, setSt) {
          double netAmount = double.tryParse(amountCtrl.text) ?? 0;
          double comm = double.tryParse(commCtrl.text) ?? 0;
          bool isTelecom = telecomServices.contains(selectedService);
          double grossAmount = isTelecom ? (netAmount + (netAmount * 0.43)) : netAmount;
          double total = grossAmount + comm;

          return AlertDialog(
            backgroundColor: ThemeService.card(context),
            title: Text('${LanguageService.tr('عملية', 'Operation')} - ${machine.name}', style: TextStyle(color: ThemeService.text(context), fontSize: 18)),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                DropdownButtonFormField<String>(
                  value: selectedService,
                  decoration: InputDecoration(labelText: LanguageService.tr('الخدمة', 'Service')),
                  items: allServices.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) => setSt(() => selectedService = v!),
                ),
                const SizedBox(height: 12),
                TextField(controller: numberCtrl, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: isTelecom ? LanguageService.tr('رقم الموبايل', 'Mobile Number') : LanguageService.tr('رقم الخدمة / الفاتورة', 'Service/Bill Number'))),
                const SizedBox(height: 12),
                TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: isTelecom ? LanguageService.tr('المبلغ الصافي (مثلاً 100)', 'Net Amount (e.g. 100)') : LanguageService.tr('المبلغ المخصوم', 'Deducted Amount')), onChanged: (v) => setSt(() {})),
                const SizedBox(height: 12),
                if (isTelecom)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(LanguageService.tr('الضريبة والرسوم (43%):', 'Tax & Fees (43%):'), style: const TextStyle(color: Colors.grey)),
                        Text(NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), locale: 'en_US').format(grossAmount - netAmount), style: const TextStyle(color: AppColors.error)),
                      ],
                    ),
                  ),
                TextField(controller: commCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: LanguageService.tr('العمولة (الربح) - قابلة للتعديل', 'Commission (Profit) - editable')), onChanged: (v) => setSt(() {})),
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
                  decoration: BoxDecoration(color: ThemeService.bg(context), borderRadius: BorderRadius.circular(8)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(LanguageService.tr('الإجمالي المطلوب', 'Total Due'), style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 2, locale: 'en_US').format(total), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 18)),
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

                final err = await DbService.addMachineOp(machine.id, selectedService, numberCtrl.text, grossAmount, comm, paymentMethod, selectedWalletId, selectedCustomerId);
                if (err != null) {
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: AppColors.error));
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
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('تمت العملية ✅', 'Operation completed ✅')), backgroundColor: AppColors.success));
              }, child: Text(LanguageService.tr('تأكيد وطباعة', 'Confirm & Print'))),
            ],
          );
        },
      ),
    );
    return done;
  }
}
