import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/theme/page_transitions.dart';
import '../../data/models/customer.dart';
import '../../data/models/product.dart';
import '../../data/models/wallet.dart';
import '../customers/customers_screen.dart';
import '../inventory/inventory_screen.dart';
import '../wallets/wallets_screen.dart';

class DashboardSearchSheet {
  static void show(BuildContext context) {
    final searchCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16, right: 16, top: 16,
            bottom: MediaQuery.of(c).viewInsets.bottom + 16,
          ),
          child: StatefulBuilder(
            builder: (context, setSt) {
              final q = searchCtrl.text.trim();
              final products = q.isEmpty ? <Product>[] : DbService.searchProducts(q);
              final customers = q.isEmpty ? <Customer>[] : DbService.searchCustomers(q);
              final wallets = q.isEmpty ? <Wallet>[] : DbService.searchWallets(q);

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(LanguageService.tr('بحث', 'Search'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark)),
                      const Spacer(),
                      IconButton(icon: Icon(Icons.close, color: AppColors.textDark), onPressed: () => Navigator.pop(c)),
                    ],
                  ),
                  TextField(
                    controller: searchCtrl,
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    onChanged: (v) => setSt(() {}),
                    decoration: InputDecoration(
                      hintText: LanguageService.tr('ابحث عن منتج / عميل / محفظة...', 'Search product / customer / wallet...'),
                      prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                      filled: true,
                      fillColor: AppColors.card,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (q.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(LanguageService.tr('اكتب اسم منتج أو عميل أو محفظة', 'Type a product, customer or wallet'), style: TextStyle(color: AppColors.textLight)),
                    )
                  else if (products.isEmpty && customers.isEmpty && wallets.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(LanguageService.tr('لا يوجد نتائج', 'No results'), style: TextStyle(color: AppColors.textLight)),
                    )
                  else
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          if (products.isNotEmpty) ...[
                            Align(alignment: Alignment.centerRight, child: Padding(padding: const EdgeInsets.only(top: 8, bottom: 4), child: Text(LanguageService.tr('منتجات', 'Products'), style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark)))),
                            ...products.map((p) => ListTile(
                              leading: CircleAvatar(backgroundColor: AppColors.cardMint, child: const Icon(Icons.inventory_2, color: AppColors.primary)),
                              title: Text(p.name, style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)),
                              subtitle: Text('${LanguageService.tr('سعر:', 'Price:')} ${p.sellPrice} ${LanguageService.tr('ج', 'EGP')} | ${LanguageService.tr('متاح:', 'Available:')} ${p.qty}', style: TextStyle(color: AppColors.textLight)),
                              onTap: () {
                                Navigator.pop(c);
                                Navigator.push(context, SmoothPageRoute(page: const InventoryScreen()));
                              },
                            )),
                          ],
                          if (customers.isNotEmpty) ...[
                            Align(alignment: Alignment.centerRight, child: Padding(padding: const EdgeInsets.only(top: 8, bottom: 4), child: Text(LanguageService.tr('عملاء', 'Customers'), style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark)))),
                            ...customers.map((cu) => ListTile(
                              leading: CircleAvatar(backgroundColor: AppColors.cardMint, child: const Icon(Icons.person, color: AppColors.primary)),
                              title: Text(cu.name, style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)),
                              subtitle: Text('${LanguageService.tr('عليه:', 'Owes:')} ${cu.remaining} ${LanguageService.tr('ج', 'EGP')}', style: TextStyle(color: AppColors.textLight)),
                              onTap: () {
                                Navigator.pop(c);
                                Navigator.push(context, SmoothPageRoute(page: const CustomersScreen()));
                              },
                            )),
                          ],
                          if (wallets.isNotEmpty) ...[
                            Align(alignment: Alignment.centerRight, child: Padding(padding: const EdgeInsets.only(top: 8, bottom: 4), child: Text(LanguageService.tr('محافظ', 'Wallets'), style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark)))),
                            ...wallets.map((w) => ListTile(
                              leading: CircleAvatar(backgroundColor: AppColors.cardMint, child: const Icon(Icons.account_balance_wallet, color: AppColors.primary)),
                              title: Text(w.name, style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)),
                              subtitle: Text('${LanguageService.tr('رصيد:', 'Balance:')} ${w.balance} ${LanguageService.tr('ج', 'EGP')}', style: TextStyle(color: AppColors.textLight)),
                              onTap: () {
                                Navigator.pop(c);
                                Navigator.push(context, SmoothPageRoute(page: const WalletsScreen()));
                              },
                            )),
                          ],
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
