import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/privacy_service.dart';
import '../../core/services/theme_service.dart';
import '../../data/models/product.dart';
import '../../widgets/pin_guard.dart';
import 'add_product_screen.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});
  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  List<Product> _products = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      _products = DbService.getProducts();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: PrivacyService.hide,
      builder: (context, hide, _) {
        final formatter = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0, locale: 'en_US');

        return Scaffold(
          backgroundColor: ThemeService.bg(context),
          appBar: AppBar(
            title: Text(LanguageService.tr('المخزون والمنتجات', 'Inventory & Products'), style: TextStyle(color: ThemeService.text(context))),
            actions: [
              IconButton(
                icon: Icon(hide ? Icons.visibility_off : Icons.visibility, color: ThemeService.text(context)),
                onPressed: () => PrivacyService.toggle(),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: AppColors.primary,
            onPressed: () async {
              bool? result = await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddProductScreen()));
              if (result == true) _loadData();
            },
            child: const Icon(Icons.add, color: Colors.white),
          ),
          body: _products.isEmpty
              ? Center(child: Text(LanguageService.tr('لا يوجد منتجات، اضغط + للإضافة', 'No products, tap + to add'), style: TextStyle(color: ThemeService.textLight(context))))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _products.length,
                  itemBuilder: (context, index) {
                    final p = _products[index];
                    final qty = p.trackSerial ? p.serials.length : p.qty;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: ThemeService.card(context),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: qty <= 2 ? AppColors.error.withOpacity(0.5) : ThemeService.border(context)),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: qty <= 2 ? AppColors.error.withOpacity(0.1) : ThemeService.bg(context),
                            child: Text('$qty', style: TextStyle(color: qty <= 2 ? AppColors.error : AppColors.primary, fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.name, style: TextStyle(color: ThemeService.text(context), fontWeight: FontWeight.bold, fontSize: 16)),
                                Text('${LanguageService.tr('بيع:', 'Sell:')} ${hide ? '****' : formatter.format(p.sellPrice)}', style: TextStyle(color: ThemeService.textLight(context), fontSize: 12)),
                                if (p.trackSerial) Text('${LanguageService.tr('سيريالات:', 'Serials:')} ${p.serials.length}', style: const TextStyle(color: AppColors.primary, fontSize: 11)),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            tooltip: LanguageService.tr('تعديل', 'Edit'),
                            onPressed: () async {
                              if (!await PinGuard.verify(context)) return;
                              if (!context.mounted) return;
                              bool? result = await Navigator.push(context, MaterialPageRoute(builder: (_) => AddProductScreen(existingProduct: p)));
                              if (result == true) _loadData();
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: AppColors.error),
                            onPressed: () async {
                              if (!await PinGuard.verify(context)) return;
                              await DbService.deleteProduct(p.id);
                              _loadData();
                            },
                          )
                        ],
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
