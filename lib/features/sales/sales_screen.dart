import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../data/models/product.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});
  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  List<Product> _products = [];
  Map<String, int> _cart = {}; // ID -> Qty
  String _search = "";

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

  double get _cartTotal {
    double total = 0;
    _cart.forEach((id, qty) {
      final p = _products.firstWhere((e) => e.id == id);
      total += p.sellPrice * qty;
    });
    return total;
  }

  double get _cartProfit {
    double profit = 0;
    _cart.forEach((id, qty) {
      final p = _products.firstWhere((e) => e.id == id);
      profit += (p.sellPrice - p.buyPrice) * qty;
    });
    return profit;
  }

  void _addToCart(Product p) {
    if (p.qty <= (_cart[p.id] ?? 0)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الكمية غير متوفرة!'), backgroundColor: AppColors.error));
      return;
    }
    setState(() {
      _cart[p.id] = (_cart[p.id] ?? 0) + 1;
    });
  }

  void _removeFromCart(String id) {
    setState(() {
      if ((_cart[id] ?? 0) > 1) {
        _cart[id] = _cart[id]! - 1;
      } else {
        _cart.remove(id);
      }
    });
  }

  void _checkout() async {
    final formatter = NumberFormat.currency(symbol: 'ج', decimalDigits: 0, locale: 'ar_EG');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('تأكيد الدفع', style: TextStyle(color: AppColors.primary)),
        content: Text('الإجمالي: ${formatter.format(_cartTotal)}\nهل تريد إتمام العملية؟', style: const TextStyle(color: AppColors.textDark)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              await DbService.processSale(_cart, 'CASH', _cartTotal, _cartProfit);
              setState(() {
                _cart.clear();
                _loadData();
              });
              if (context.mounted) Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت العملية بنجاح ✅'), backgroundColor: AppColors.success));
            },
            child: const Text('دفع كاش', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(symbol: 'ج', decimalDigits: 0, locale: 'ar_EG');
    final filtered = _products.where((p) => p.name.contains(_search)).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('المبيعات (الكاشير)')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(hintText: 'ابحث عن منتج...', prefixIcon: Icon(Icons.search)),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 1.2, crossAxisSpacing: 10, mainAxisSpacing: 10),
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
                        Text(formatter.format(_cartTotal), style: const TextStyle(color: AppColors.gold, fontSize: 20, fontWeight: FontWeight.bold)),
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
