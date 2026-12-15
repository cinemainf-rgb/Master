import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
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
    final formatter = NumberFormat.currency(symbol: 'ج', decimalDigits: 0, locale: 'ar_EG');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('المخزون والمنتجات')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () async {
          bool? result = await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddProductScreen()));
          if (result == true) _loadData();
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: _products.isEmpty
          ? const Center(child: Text('لا يوجد منتجات، اضغط + للإضافة', style: TextStyle(color: AppColors.textLight)))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _products.length,
              itemBuilder: (context, index) {
                final p = _products[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.qty <= 2 ? AppColors.error.withOpacity(0.5) : Colors.black12),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: p.qty <= 2 ? AppColors.error.withOpacity(0.1) : AppColors.background,
                        child: Text('${p.qty}', style: TextStyle(color: p.qty <= 2 ? AppColors.error : AppColors.primary, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16)),
                            Text('بيع: ${formatter.format(p.sellPrice)}', style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
                          ],
                        ),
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
  }
}
