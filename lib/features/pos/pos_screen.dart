import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../data/models/product.dart';
import '../../data/models/cart_item.dart';
import '../inventory/inventory_screen.dart'; // عشان زرار الباركود

class PosScreen extends StatefulWidget {
  const PosScreen({super.key});
  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  List<Product> _products = [];
  List<CartItem> _cart = [];
  String _search = "";
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  void _loadProducts() {
    setState(() => _products = DbService.getProducts());
  }

  double get _total => _cart.fold(0.0, (sum, item) => sum + (item.price * item.qty));

  void _addToCart(Product p) {
    if (p.qty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الكمية غير متوفرة!'), backgroundColor: AppColors.error));
      return;
    }
    
    setState(() {
      int idx = _cart.indexWhere((e) => e.productId == p.id);
      if (idx >= 0) {
        if (_cart[idx].qty < p.qty) _cart[idx].qty++;
        else ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('وصلت للحد الأقصى!')));
      } else {
        _cart.add(CartItem(productId: p.id, name: p.name, price: p.sellPrice, qty: 1));
      }
    });
  }

  Future<void> _openScanner() async {
    Navigator.push(context, MaterialPageRoute(builder: (c) => const BarcodeScannerScreen())).then((code) {
      if (code != null && code is String) {
        try {
          final p = _products.firstWhere((e) => e.barcode == code);
          _addToCart(p);
        } catch (e) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('المنتج غير موجود!')));
        }
      }
    });
  }

  void _checkout() async {
    final wallets = DbService.getWallets();
    String payMethod = 'CASH';

    showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (context, setSt) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('إتمام الدفع', style: TextStyle(color: AppColors.primary)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('طريقة الدفع:', style: TextStyle(color: AppColors.textLight)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: payMethod,
                items: [
                  const DropdownMenuItem(value: 'CASH', child: Text('الخزنة (كاش)')),
                  ...wallets.map((w) => DropdownMenuItem(value: w.id, child: Text(w.name))),
                ],
                onChanged: (v) => setSt(() => payMethod = v!),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              onPressed: () async {
                await DbService.processSale(_cart, payMethod);
                setState(() { _cart.clear(); _loadProducts(); });
                if (c.mounted) Navigator.pop(c);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت العملية بنجاح ✅'), backgroundColor: AppColors.success));
              },
              child: const Text('تأكيد', style: TextStyle(color: Colors.white)),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(symbol: 'ج', decimalDigits: 0, locale: 'ar_EG');
    final filtered = _products.where((p) => p.name.contains(_search) || p.barcode.contains(_search)).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('نقطة البيع (الكاشير)'),
        actions: [
          IconButton(icon: const Icon(Icons.qr_code_scanner, color: AppColors.primary), onPressed: _openScanner),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(hintText: 'ابحث عن منتج...', prefixIcon: Icon(Icons.search, color: AppColors.primary)),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 1.1, crossAxisSpacing: 10, mainAxisSpacing: 10),
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final p = filtered[index];
                return InkWell(
                  onTap: () => _addToCart(p),
                  child: Container(
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.inventory_2, size: 32, color: AppColors.primary),
                        const SizedBox(height: 8),
                        Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                        Text(formatter.format(p.sellPrice), style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.bold)),
                        Text('متاح: ${p.qty}', style: TextStyle(color: p.qty <= 2 ? AppColors.error : AppColors.textLight, fontSize: 11)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (_cart.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
              child: Row(
                children: [
                  CircleAvatar(backgroundColor: AppColors.gold, child: Text('${_cart.length}', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold))),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('الإجمالي', style: TextStyle(color: Colors.white70, fontSize: 12)),
                        Text(formatter.format(_total), style: const TextStyle(color: AppColors.gold, fontSize: 20, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold),
                    onPressed: _checkout,
                    child: const Text('الدفع', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                  )
                ],
              ),
            )
        ],
      ),
    );
  }
}
