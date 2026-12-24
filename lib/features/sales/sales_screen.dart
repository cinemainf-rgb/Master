import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/privacy_service.dart';
import '../../core/services/theme_service.dart';
import '../../data/models/product.dart';
import '../../widgets/barcode_scanner.dart';
import 'sales_checkout_dialog.dart';
import 'sales_return_dialog.dart';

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

  int get _cartCount => _cart.values.fold(0, (sum, e) => sum + e);

  void _addToCart(Product p) {
    if (p.trackSerial) {
      if (p.serials.length <= (_cart[p.id] ?? 0)) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('لا يوجد سيريالات متاحة!', 'No serials available!')), backgroundColor: AppColors.error));
        return;
      }
      setState(() => _cart[p.id] = (_cart[p.id] ?? 0) + 1);
      return;
    }
    if (p.qty <= (_cart[p.id] ?? 0)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('الكمية المتاحة خلصت!', 'Stock limit reached!')), backgroundColor: AppColors.warning));
      return;
    }
    setState(() => _cart[p.id] = (_cart[p.id] ?? 0) + 1);
  }

  void _decreaseFromCart(Product p) {
    final current = _cart[p.id] ?? 0;
    if (current <= 1) {
      setState(() => _cart.remove(p.id));
    } else {
      setState(() => _cart[p.id] = current - 1);
    }
  }

  void _removeFromCart(Product p) {
    setState(() => _cart.remove(p.id));
  }

  void _openScanner() async {
    final scannedCode = await Navigator.push(context, MaterialPageRoute(builder: (c) => const BarcodeScannerScreen()));
    if (scannedCode != null && scannedCode is String) {
      Product? found;
      for (final p in _products) {
        if (p.barcode == scannedCode || p.serials.contains(scannedCode)) {
          found = p;
          break;
        }
      }
      if (found != null) {
        _addToCart(found);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${LanguageService.tr('تم إضافة', 'Added')} ${found.name}')));
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('المنتج غير موجود!', 'Product not found!'))));
      }
    }
  }

  // ===== عرض وإدارة السلة =====
  void _showCartSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: ThemeService.bg(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) {
        return StatefulBuilder(
          builder: (context, setSt) {
            return ValueListenableBuilder<bool>(
              valueListenable: PrivacyService.hide,
              builder: (context, hide, _) {
                final fmt = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0, locale: 'en_US');
                final items = _cart.entries.toList();

                return Container(
                  height: MediaQuery.of(context).size.height * 0.75,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Text(LanguageService.tr('السلة', 'Cart'), style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: ThemeService.text(context))),
                          const SizedBox(width: 8),
                          CircleAvatar(radius: 12, backgroundColor: AppColors.primary, child: Text('$_cartCount', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold))),
                          const Spacer(),
                          if (items.isNotEmpty)
                            TextButton.icon(
                              onPressed: () {
                                setState(() => _cart.clear());
                                setSt(() {});
                                if (c.mounted) Navigator.pop(c);
                              },
                              icon: const Icon(Icons.delete_sweep, color: Colors.red, size: 18),
                              label: Text(LanguageService.tr('تفريغ', 'Clear'), style: const TextStyle(color: Colors.red, fontSize: 12)),
                            ),
                          IconButton(icon: Icon(Icons.close, color: ThemeService.text(context)), onPressed: () => Navigator.pop(c)),
                        ],
                      ),
                      Divider(color: ThemeService.border(context)),
                      Expanded(
                        child: items.isEmpty
                            ? Center(child: Text(LanguageService.tr('السلة فاضية', 'Cart is empty'), style: TextStyle(color: ThemeService.textLight(context))))
                            : ListView.builder(
                                itemCount: items.length,
                                itemBuilder: (context, i) {
                                  final entry = items[i];
                                  final p = _products.firstWhere((el) => el.id == entry.key);
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: ThemeService.card(context),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: ThemeService.border(context)),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(p.name, style: TextStyle(fontWeight: FontWeight.bold, color: ThemeService.text(context))),
                                              Text(
                                                '${hide ? '****' : fmt.format(p.sellPrice)} × ${entry.value} = ${hide ? '****' : fmt.format(p.sellPrice * entry.value)}',
                                                style: TextStyle(color: ThemeService.textLight(context), fontSize: 12),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.remove_circle, color: Colors.red, size: 24),
                                          onPressed: () {
                                            _decreaseFromCart(p);
                                            setSt(() {});
                                            setState(() {});
                                          },
                                        ),
                                        Text('${entry.value}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: ThemeService.text(context))),
                                        IconButton(
                                          icon: const Icon(Icons.add_circle, color: AppColors.primary, size: 24),
                                          onPressed: () {
                                            _addToCart(p);
                                            setSt(() {});
                                            setState(() {});
                                          },
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete, color: AppColors.error, size: 20),
                                          onPressed: () {
                                            _removeFromCart(p);
                                            setSt(() {});
                                            setState(() {});
                                          },
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                      ),
                      if (items.isNotEmpty) ...[
                        Divider(color: ThemeService.border(context)),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(LanguageService.tr('الإجمالي', 'Total'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: ThemeService.text(context))),
                              Text(hide ? '****' : fmt.format(_cartTotal), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: AppColors.primary)),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () {
                              Navigator.pop(c);
                              _checkout();
                            },
                            icon: const Icon(Icons.payment, color: Colors.white),
                            label: Text(LanguageService.tr('متابعة الدفع', 'Proceed to Payment'), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<Map<String, List<String>>?> _pickSerials() async {
    final Map<String, List<String>> chosen = {};
    final serialProducts = _cart.keys.where((id) {
      final p = _products.firstWhere((el) => el.id == id);
      return p.trackSerial;
    }).toList();
    if (serialProducts.isEmpty) return chosen;

    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (context, setSt) {
          return AlertDialog(
            backgroundColor: ThemeService.card(context),
            title: Text(LanguageService.tr('اختر السيريالات', 'Select Serials')),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView(
                shrinkWrap: true,
                children: serialProducts.map((pid) {
                  final p = _products.firstWhere((el) => el.id == pid);
                  final qtyNeeded = _cart[pid]!;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${p.name} ($qtyNeeded)', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: p.serials.map((s) {
                          final isSelected = chosen[pid]?.contains(s) ?? false;
                          return GestureDetector(
                            onTap: () {
                              setSt(() {
                                chosen.putIfAbsent(pid, () => []);
                                if (isSelected) {
                                  chosen[pid]!.remove(s);
                                } else if (chosen[pid]!.length < qtyNeeded) {
                                  chosen[pid]!.add(s);
                                }
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.primary : ThemeService.card(context),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.primary),
                              ),
                              child: Text(s, style: TextStyle(color: isSelected ? Colors.white : AppColors.primary, fontSize: 12)),
                            ),
                          );
                        }).toList(),
                      ),
                      const Divider(height: 24),
                    ],
                  );
                }).toList(),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: Text(LanguageService.tr('إلغاء', 'Cancel'))),
              ElevatedButton(
                onPressed: () {
                  for (final pid in serialProducts) {
                    if ((chosen[pid]?.length ?? 0) != _cart[pid]) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('اختر عدد السيريالات المطلوبة!', 'Select the required number of serials!'))));
                      return;
                    }
                  }
                  Navigator.pop(c, true);
                },
                child: Text(LanguageService.tr('تأكيد', 'Confirm')),
              ),
            ],
          );
        },
      ),
    );
    if (ok != true) return null;
    return chosen;
  }

  Future<void> _checkout() async {
    final soldSerials = await _pickSerials();
    if (soldSerials == null) return;
    if (!mounted) return;

    final done = await SalesCheckoutDialog.show(
      context: context,
      cart: _cart,
      products: _products,
      cartTotal: _cartTotal,
      cartProfit: _cartProfit,
      soldSerials: soldSerials,
    );
    if (done) {
      setState(() { _cart.clear(); _loadData(); });
    }
  }

  Future<void> _showReturn() async {
    final done = await SalesReturnDialog.show(
      context: context,
      products: _products,
      onDone: _loadData,
    );
    if (done) _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: PrivacyService.hide,
      builder: (context, hide, _) {
        final fmt = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0, locale: 'en_US');
        final filtered = _products.where((p) => p.name.contains(_search) || p.barcode.contains(_search)).toList();

        return Scaffold(
          backgroundColor: ThemeService.bg(context),
          appBar: AppBar(
            title: Text(LanguageService.tr('الكاشير', 'Cashier'), style: TextStyle(color: ThemeService.text(context))),
            actions: [
              IconButton(
                icon: Icon(hide ? Icons.visibility_off : Icons.visibility, color: ThemeService.text(context)),
                onPressed: () => PrivacyService.toggle(),
              ),
              IconButton(
                icon: const Icon(Icons.assignment_return, color: AppColors.primary, size: 28),
                tooltip: LanguageService.tr('مرتجع', 'Return'),
                onPressed: _showReturn,
              ),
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
                style: TextStyle(color: ThemeService.text(context)),
                onChanged: (v) => setState(() => _search = v),
                decoration: InputDecoration(
                  hintText: LanguageService.tr('بحث بالاسم أو الباركود...', 'Search by name or barcode...'),
                  hintStyle: TextStyle(color: ThemeService.textLight(context)),
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: ThemeService.card(context),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: ThemeService.border(context))),
                ),
              ),
            ),
            Expanded(child: GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 1.2, crossAxisSpacing: 10, mainAxisSpacing: 10),
              itemCount: filtered.length,
              itemBuilder: (c, i) {
                final p = filtered[i];
                final qty = p.trackSerial ? p.serials.length : p.qty;
                final inCart = _cart[p.id] ?? 0;
                return InkWell(
                  onTap: () => _addToCart(p),
                  onLongPress: () {
                    if (inCart > 0) _decreaseFromCart(p);
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: ThemeService.card(context),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: inCart > 0 ? AppColors.primary : ThemeService.border(context), width: inCart > 0 ? 2 : 1),
                    ),
                    child: Stack(
                      children: [
                        Center(
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            const Icon(Icons.inventory_2, size: 32, color: AppColors.primary),
                            const SizedBox(height: 8),
                            Text(p.name, style: TextStyle(fontWeight: FontWeight.bold, color: ThemeService.text(context)), textAlign: TextAlign.center),
                            Text(hide ? '****' : fmt.format(p.sellPrice), style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.bold)),
                            Text('${LanguageService.tr('متاح:', 'Available:')} $qty', style: TextStyle(fontSize: 11, color: ThemeService.textLight(context))),
                          ]),
                        ),
                        if (inCart > 0)
                          Positioned(
                            top: 4,
                            right: 4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(12)),
                              child: Text('$inCart', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            )),
            if (_cart.isNotEmpty)
              GestureDetector(
                onTap: _showCartSheet,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
                  child: Row(children: [
                    CircleAvatar(backgroundColor: AppColors.gold, child: Text('$_cartCount', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold))),
                    const SizedBox(width: 16),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Text(LanguageService.tr('الإجمالي (اضغط لعرض السلة)', 'Total (tap to view cart)'), style: const TextStyle(color: Colors.white70, fontSize: 11)),
                      Text(hide ? '****' : fmt.format(_cartTotal), style: const TextStyle(color: AppColors.gold, fontSize: 20, fontWeight: FontWeight.bold)),
                    ])),
                    IconButton(
                      icon: const Icon(Icons.shopping_cart, color: Colors.white70, size: 22),
                      onPressed: _showCartSheet,
                    ),
                    ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold), onPressed: _checkout, child: Text(LanguageService.tr('دفع', 'Pay'), style: const TextStyle(color: AppColors.primary))),
                  ]),
                ),
              )
          ]),
        );
      },
    );
  }
}
