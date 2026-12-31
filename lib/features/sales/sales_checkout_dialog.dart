import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/printer_service.dart';
import '../../core/services/theme_service.dart';
import '../../data/models/product.dart';

class SalesCheckoutDialog {
  static Future<bool> show({
    required BuildContext context,
    required Map<String, int> cart,
    required List<Product> products,
    required double cartTotal,
    required double cartProfit,
    required Map<String, List<String>> soldSerials,
  }) async {
    final fmt = NumberFormat.currency(
      symbol: LanguageService.tr('ج', 'EGP'),
      decimalDigits: 0,
      locale: 'en_US',
    );
    String payMethod = LanguageService.tr('كاش', 'Cash');
    String? selectedWalletId;
    String? selectedCustomerId;
    double discount = 0;
    final discountCtrl = TextEditingController(text: '0');
    final wallets = DbService.getWallets();
    final customers = DbService.getCustomers();
    bool done = false;

    await showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (context, setSt) {
          double finalTotal = cartTotal - discount;
          if (finalTotal < 0) finalTotal = 0;

          return AlertDialog(
            backgroundColor: ThemeService.surface(context),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: Text(
              LanguageService.tr('تأكيد الدفع', 'Confirm Payment'),
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          LanguageService.tr('الإجمالي:', 'Total:'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          fmt.format(cartTotal),
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: discountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: LanguageService.tr('الخصم', 'Discount'),
                    ),
                    onChanged: (v) =>
                        setSt(() => discount = double.tryParse(v) ?? 0),
                  ),
                  if (discount > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.success.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              LanguageService.tr(
                                  'المطلوب بعد الخصم:', 'Due after discount:'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.success,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              fmt.format(finalTotal),
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: AppColors.success,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: payMethod,
                    decoration: InputDecoration(
                      labelText:
                          LanguageService.tr('طريقة الدفع', 'Payment Method'),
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
                    onChanged: (v) => setSt(() => payMethod = v!),
                  ),
                  const SizedBox(height: 12),
                  if (payMethod == LanguageService.tr('محفظة', 'Wallet'))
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
                  if (payMethod == LanguageService.tr('أجل', 'Credit'))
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
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: Text(LanguageService.tr('إلغاء', 'Cancel')),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (payMethod == LanguageService.tr('محفظة', 'Wallet') &&
                      selectedWalletId == null) {
                    if (c.mounted) {
                      ScaffoldMessenger.of(c).showSnackBar(SnackBar(
                        content: Text(LanguageService.tr(
                            'اختر المحفظة!', 'Select wallet!')),
                        backgroundColor: AppColors.error,
                      ));
                    }
                    return;
                  }
                  if (payMethod == LanguageService.tr('أجل', 'Credit') &&
                      selectedCustomerId == null) {
                    if (c.mounted) {
                      ScaffoldMessenger.of(c).showSnackBar(SnackBar(
                        content: Text(LanguageService.tr(
                            'اختر العميل!', 'Select customer!')),
                        backgroundColor: AppColors.error,
                      ));
                    }
                    return;
                  }

                  final err = await DbService.processSale(
                    cart,
                    payMethod,
                    finalTotal,
                    cartProfit,
                    walletId: selectedWalletId,
                    customerId: selectedCustomerId,
                    discount: discount,
                    soldSerials: soldSerials,
                  );
                  if (err != null) {
                    if (c.mounted) {
                      ScaffoldMessenger.of(c).showSnackBar(SnackBar(
                        content: Text(err),
                        backgroundColor: AppColors.error,
                      ));
                    }
                    return;
                  }

                  final items = cart.entries.map((e) {
                    final p = products.firstWhere((el) => el.id == e.key);
                    final serialList = soldSerials[p.id];
                    return {
                      'name': serialList != null && serialList.isNotEmpty
                          ? '${p.name} [${serialList.join(",")}]'
                          : p.name,
                      'qty': e.value,
                      'price': p.sellPrice,
                    };
                  }).toList();

                  await PrinterService.printReceipt(
                    storeName: 'FAZLAKA',
                    items: items,
                    total: finalTotal,
                    date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
                  );

                  done = true;
                  if (c.mounted) Navigator.pop(c);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(LanguageService.tr(
                          'تمت العملية وطباعة الفاتورة', 'Sale & print completed')),
                      backgroundColor: AppColors.success,
                    ));
                  }
                },
                child: Text(LanguageService.tr('دفع وطباعة', 'Pay & Print')),
              ),
            ],
          );
        },
      ),
    );
    return done;
  }
}
