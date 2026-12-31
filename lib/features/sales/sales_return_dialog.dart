import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/theme_service.dart';
import '../../data/models/product.dart';

class SalesReturnDialog {
  static Future<bool> show({
    required BuildContext context,
    required List<Product> products,
    required VoidCallback onDone,
  }) async {
    Product? selectedProduct;
    int qty = 1;
    double total = 0;
    String payMethod = LanguageService.tr('كاش', 'Cash');
    String? selectedWalletId;
    String? selectedCustomerId;
    final List<String> returnSerials = [];
    final wallets = DbService.getWallets();
    final customers = DbService.getCustomers();
    bool done = false;

    await showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (context, setSt) {
          return AlertDialog(
            backgroundColor: ThemeService.surface(context),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: Text(
              LanguageService.tr('مرتجع', 'Return'),
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<Product>(
                    value: selectedProduct,
                    decoration: InputDecoration(
                      labelText:
                          LanguageService.tr('اختر المنتج', 'Select Product'),
                    ),
                    items: products
                        .map((p) =>
                            DropdownMenuItem(value: p, child: Text(p.name)))
                        .toList(),
                    onChanged: (v) {
                      setSt(() {
                        selectedProduct = v;
                        returnSerials.clear();
                        if (v != null && !v.trackSerial) {
                          total = v.sellPrice * qty;
                        } else {
                          total = 0;
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  if (selectedProduct != null &&
                      !selectedProduct!.trackSerial) ...[
                    TextField(
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText:
                            LanguageService.tr('الكمية', 'Quantity'),
                      ),
                      onChanged: (v) {
                        setSt(() {
                          qty = int.tryParse(v) ?? 1;
                          total = (selectedProduct?.sellPrice ?? 0) * qty;
                        });
                      },
                    ),
                  ],
                  if (selectedProduct != null &&
                      selectedProduct!.trackSerial) ...[
                    Text(
                      LanguageService.tr(
                        'اكتب السيريالات المرتجعة',
                        'Enter returned serials',
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        color: ThemeService.textMuted(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      decoration: InputDecoration(
                        labelText:
                            LanguageService.tr('السيريال', 'Serial'),
                      ),
                      onSubmitted: (v) {
                        final s = v.trim();
                        if (s.isEmpty) return;
                        setSt(() {
                          if (!returnSerials.contains(s)) {
                            returnSerials.add(s);
                          }
                          qty = returnSerials.length;
                          total = (selectedProduct?.sellPrice ?? 0) * qty;
                        });
                      },
                    ),
                    if (returnSerials.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: returnSerials
                              .map((s) => Chip(
                                    label: Text(s,
                                        style: const TextStyle(fontSize: 11)),
                                    onDeleted: () => setSt(() {
                                      returnSerials.remove(s);
                                      qty = returnSerials.length;
                                      total =
                                          (selectedProduct?.sellPrice ?? 0) *
                                              qty;
                                    }),
                                  ))
                              .toList(),
                        ),
                      ),
                  ],
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: payMethod,
                    decoration: InputDecoration(
                      labelText: LanguageService.tr(
                          'طريقة الاسترداد', 'Refund Method'),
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
                  const SizedBox(height: 12),
                  Text(
                    '${LanguageService.tr('الإجمالي:', 'Total:')} ${NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), locale: 'en_US').format(total)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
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
              ElevatedButton(
                onPressed: () async {
                  if (selectedProduct == null || qty <= 0) return;
                  final err = await DbService.processReturn(
                    selectedProduct!.id,
                    qty,
                    total,
                    payMethod,
                    walletId: selectedWalletId,
                    customerId: selectedCustomerId,
                    serials: returnSerials,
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
                  done = true;
                  onDone();
                  if (c.mounted) Navigator.pop(c);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(LanguageService.tr(
                          'تم المرتجع', 'Return completed')),
                      backgroundColor: AppColors.success,
                    ));
                  }
                },
                child: Text(LanguageService.tr('تأكيد المرتجع', 'Confirm Return')),
              ),
            ],
          );
        },
      ),
    );
    return done;
  }
}
