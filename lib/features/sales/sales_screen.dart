import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/printer_service.dart';
import '../../data/models/product.dart';
import '../../data/models/wallet.dart';
import '../../data/models/customer.dart';
import '../../widgets/barcode_scanner.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});
  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  List<Product> _products = [];
  Map<String, int> _cart = {};
  String _search = "";

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() => setState(() => _products = DbService.getProducts());

  double get _cartTotal => _cart.entries.fold(0.0, (sum, e) {
    final p = _products.firstWhere((el) => el.id == e.key);
    return sum + (p.sellPrice * e.value);
  });

  double get _cartProfit => _cart.entries.fold(0.0, (sum, e) {
    final p = _products.firstWhere((el) => el.id == e.key);
    return sum + ((p.sellPrice - p.buyPrice) * e.value);
  });

  void _addToCart(Product p) {
    if (p.qty <= (_cart[p.id] ?? 0)) return;
    setState(() => _cart[p.id] = (_cart[p.id] ?? 0) + 1);
  }

  void _openScanner() async {
    final scannedCode = await Navigator.push(context, MaterialPageRoute(builder: (c) => const BarcodeScannerScreen()));
    if (scannedCode != null && scannedCode is String) {
      try {
        final p = _products.firstWhere((e) => e.barcode == scannedCode);
        _addToCart(p);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم إضافة ${p.name}')));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('المنتج غير موجود!')));
      }
    }
  }

  void _checkout() async {
    final fmt = NumberFormat.currency(symbol: 'ج', decimalDigits: 0);
    String payMethod = 'كاش';
    String? selectedWalletId;
    String? selectedCustomerId;
    final wallets = DbService.getWallets();
    final customers = DbService.getCustomers();

    showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (context, setSt) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('تأكيد الدفع', style: TextStyle(color: AppColors.primary)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('الإجمالي: ${fmt.format(_cartTotal)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: payMethod,
                  decoration: const InputDecoration(labelText: 'طريقة الدفع'),
                  items: ['كاش', 'محفظة', 'أجل'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) => setSt(() => payMethod = v!),
                ),
                const SizedBox(height: 12),
                if (payMethod == 'محفظة')
                  DropdownButtonFormField<String>(
                    value: selectedWalletId,
                    decoration: const InputDecoration(labelText: 'اختر المحفظة'),
                    items: wallets.map((w) => DropdownMenuItem(value: w.id, child: Text(w.name))).toList(),
                    onChanged: (v) => setSt(() => selectedWalletId = v),
                  ),
                if (payMethod == 'أجل')
                  DropdownButtonFormField<String>(
                    value: selectedCustomerId,
                    decoration: const InputDecoration(labelText: 'اختر العميل'),
                    items: customers.map((cu) => DropdownMenuItem(value: cu.id, child: Text(cu.name))).toList(),
                    onChanged: (v) => setSt(() => selectedCustomerId = v),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                if (payMethod == 'محفظة' && selectedWalletId == null) {
                  if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('اختر المحفظة!'), backgroundColor: AppColors.error));
                  return;
                }
                if (payMethod == 'أجل' && selectedCustomerId == null) {
                  if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('اختر العميل!'), backgroundColor: AppColors.error));
                  return;
                }

                final err = await DbService.processSale(
                  _cart,
                  payMethod,
                  _cartTotal,
                  _cartProfit,
                  walletId: selectedWalletId,
                  customerId: selectedCustomerId,
                );
                if (err != null) {
                  if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(err), backgroundColor: AppColors.error));
                  return;
                }

                final items = _cart.entries.map((e) {
                  final p = _products.firstWhere((el) => el.id == e.key);
                  return {'name': p.name, 'qty': e.value, 'price': p.sellPrice};
                }).toList();

                await PrinterService.printReceipt(
                  storeName: 'FAZLAKA',
                  items: items,
                  total: _cartTotal,
                  date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())
                );

                setState(() { _cart.clear(); _loadData(); });
                if (c.mounted) Navigator.pop(c);
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت العملية وطباعة الفاتورة ✅'), backgroundColor: AppColors.success));
              },
              child: const Text('دفع وطباعة'),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(symbol: 'ج', decimalDigits: 0);
    final filtered = _products.where((p) => p.name.contains(_search) || p.barcode.contains(_search)).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('الكاشير'),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner, color: AppColors.primary, size: 28),
            onPressed: _openScanner,
          )
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            onChanged: (v) => setState(() => _search = v),
            decoration: const InputDecoration(hintText: 'بحث بالاسم أو الباركود...', prefixIcon: Icon(Icons.search))
          ),
        ),
        Expanded(child: GridView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 1.2, crossAxisSpacing: 10, mainAxisSpacing: 10),
          itemCount: filtered.length,
          itemBuilder: (c, i) {
            final p = filtered[i];
            return InkWell(
              onTap: () => _addToCart(p),
              child: Container(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.inventory_2, size: 32, color: AppColors.primary),
                  const SizedBox(height: 8),
                  Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                  Text(fmt.format(p.sellPrice), style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.bold)),
                  Text('متاح: ${p.qty}', style: const TextStyle(fontSize: 11, color: AppColors.textLight)),
                ]),
              ),
            );
          },
        )),
        if (_cart.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
            child: Row(children: [
              CircleAvatar(backgroundColor: AppColors.gold, child: Text('${_cart.length}', style: const TextStyle(color: AppColors.primary))),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                const Text('الإجمالي', style: TextStyle(color: Colors.white70, fontSize: 12)),
                Text(fmt.format(_cartTotal), style: const TextStyle(color: AppColors.gold, fontSize: 20, fontWeight: FontWeight.bold)),
              ])),
              ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold), onPressed: _checkout, child: const Text('دفع', style: TextStyle(color: AppColors.primary))),
            ]),
          )
      ]),
    );
  }
}
