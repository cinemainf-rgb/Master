import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../data/models/product.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});
  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  List<Product> _products = [];
  bool _hideBalance = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      _products = DbService.getProducts();
      _hideBalance = DbService.isBalanceHidden();
    });
  }

  void _toggleHide() async {
    await DbService.setBalanceHidden(!_hideBalance);
    _loadData();
  }

  // ================= إضافة / تعديل منتج =================
  void _showProductDialog({Product? existingProduct}) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existingProduct?.name);
    final barcodeCtrl = TextEditingController(text: existingProduct?.barcode);
    final buyCtrl = TextEditingController(text: existingProduct?.buyPrice.toString());
    final sellCtrl = TextEditingController(text: existingProduct?.sellPrice.toString());
    final qtyCtrl = TextEditingController(text: existingProduct?.qty.toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(existingProduct == null ? 'إضافة منتج جديد' : 'تعديل المنتج', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'اسم المنتج'),
                  validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: barcodeCtrl,
                        decoration: const InputDecoration(labelText: 'الباركود'),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.qr_code_scanner, color: AppColors.primary),
                      onPressed: () async {
                        Navigator.push(context, MaterialPageRoute(builder: (c) => const BarcodeScannerScreen())).then((code) {
                          if (code != null && code is String) barcodeCtrl.text = code;
                        });
                      },
                    )
                  ],
                ),
                TextFormField(
                  controller: buyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'سعر الشراء'),
                ),
                TextFormField(
                  controller: sellCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'سعر البيع'),
                  validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                ),
                TextFormField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'الكمية'),
                  validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final newProduct = Product(
                id: existingProduct?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                name: nameCtrl.text,
                barcode: barcodeCtrl.text,
                buyPrice: double.tryParse(buyCtrl.text) ?? 0,
                sellPrice: double.parse(sellCtrl.text),
                qty: int.parse(qtyCtrl.text),
              );
              await DbService.saveProduct(newProduct);
              _loadData();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('حفظ', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(symbol: 'ج', decimalDigits: 0, locale: 'ar_EG');
    final hideText = '****';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('إدارة المخزون والمنتجات'),
        actions: [
          IconButton(
            icon: Icon(_hideBalance ? Icons.visibility_off : Icons.visibility, color: AppColors.primary),
            onPressed: _toggleHide,
          )
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () => _showProductDialog(),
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
                            if (p.barcode.isNotEmpty)
                              Text('باركود: ${p.barcode}', style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
                            const SizedBox(height: 4),
                            Text('شراء: ${_hideBalance ? hideText : formatter.format(p.buyPrice)} | بيع: ${_hideBalance ? hideText : formatter.format(p.sellPrice)}', style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blueAccent),
                        onPressed: () => _showProductDialog(existingProduct: p),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: AppColors.error),
                        onPressed: () async {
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

// ================= شاشة قراءة الباركود =================
class BarcodeScannerScreen extends StatefulWidget {
  const BarcodeScannerScreen({super.key});
  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  final MobileScannerController controller = MobileScannerController();
  bool _isScanned = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مسح الباركود')),
      body: MobileScanner(
        controller: controller,
        onDetect: (BarcodeCapture capture) {
          if (_isScanned) return;
          final List<Barcode> barcodes = capture.barcodes;
          for (final barcode in barcodes) {
            if (barcode.rawValue != null) {
              _isScanned = true;
              Navigator.pop(context, barcode.rawValue);
              break;
            }
          }
        },
      ),
    );
  }
}
