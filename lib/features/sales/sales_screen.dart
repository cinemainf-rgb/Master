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
  String _search = '';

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
        _snack(LanguageService.tr('لا يوجد سيريالات متاحة', 'No serials available'), isError: true);
        return;
      }
      setState(() => _cart[p.id] = (_cart[p.id] ?? 0) + 1);
      return;
    }
    if (p.qty <= (_cart[p.id] ?? 0)) {
      _snack(LanguageService.tr('الكمية المتاحة خلصت', 'Stock limit reached'), isError: false);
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

  void _snack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
      backgroundColor: isError ? AppColors.error : AppColors.warning,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  void _openScanner() async {
    final scannedCode = await Navigator.push(
      context,
      MaterialPageRoute(builder: (c) => const BarcodeScannerScreen()),
    );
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
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                '${LanguageService.tr('تم إضافة', 'Added')} ${found.name}'),
            backgroundColor: AppColors.success,
          ));
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(LanguageService.tr(
                'المنتج غير موجود!', 'Product not found!')),
            backgroundColor: AppColors.error,
          ));
        }
      }
    }
  }

  void _showCartSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: ThemeService.bg(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (c) {
        return StatefulBuilder(
          builder: (context, setSt) {
            return ValueListenableBuilder<bool>(
              valueListenable: PrivacyService.hide,
              builder: (context, hide, _) {
                final fmt = NumberFormat.currency(
                  symbol: LanguageService.tr('ج', 'EGP'),
                  decimalDigits: 0,
                  locale: 'en_US',
                );
                final items = _cart.entries.toList();

                return Container(
                  height: MediaQuery.of(context).size.height * 0.78,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: ThemeService.border(context),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Icon(Icons.shopping_cart_rounded,
                              color: AppColors.primary),
                          const SizedBox(width: 8),
                          Text(
                            LanguageService.tr('السلة', 'Cart'),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: ThemeService.text(context),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$_cartCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (items.isNotEmpty)
                            TextButton.icon(
                              onPressed: () {
                                setState(() => _cart.clear());
                                setSt(() {});
                                if (c.mounted) Navigator.pop(c);
                              },
                              icon: const Icon(Icons.delete_sweep_rounded,
                                  color: AppColors.error, size: 18),
                              label: Text(
                                LanguageService.tr('تفريغ', 'Clear'),
                                style: const TextStyle(
                                    color: AppColors.error, fontSize: 12),
                              ),
                            ),
                          IconButton(
                            icon: Icon(Icons.close_rounded,
                                color: ThemeService.textMuted(context)),
                            onPressed: () => Navigator.pop(c),
                          ),
                        ],
                      ),
                      Divider(color: ThemeService.border(context)),
                      Expanded(
                        child: items.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.shopping_cart_outlined,
                                      size: 64,
                                      color: ThemeService.textMuted(context)
                                          .withOpacity(0.5),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      LanguageService.tr(
                                          'السلة فاضية', 'Cart is empty'),
                                      style: TextStyle(
                                        color: ThemeService.textMuted(context),
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.builder(
                                itemCount: items.length,
                                itemBuilder: (context, i) {
                                  final entry = items[i];
                                  final p = _products
                                      .firstWhere((el) => el.id == entry.key);
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: ThemeService.surface(context),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                          color: ThemeService.border(context)),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color: AppColors.primary
                                                .withOpacity(0.14),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: const Icon(
                                            Icons.inventory_2_rounded,
                                            color: AppColors.primary,
                                            size: 18,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                p.name,
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  color: ThemeService.text(
                                                      context),
                                                  fontSize: 13.5,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${hide ? '****' : fmt.format(p.sellPrice)} × ${entry.value}',
                                                style: TextStyle(
                                                  color: ThemeService.textMuted(
                                                      context),
                                                  fontSize: 11.5,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                              Icons.remove_circle_rounded,
                                              color: AppColors.error,
                                              size: 26),
                                          onPressed: () {
                                            _decreaseFromCart(p);
                                            setSt(() {});
                                            setState(() {});
                                          },
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary
                                                .withOpacity(0.14),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            '${entry.value}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w900,
                                              fontSize: 14,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                              Icons.add_circle_rounded,
                                              color: AppColors.primary,
                                              size: 26),
                                          onPressed: () {
                                            _addToCart(p);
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
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                LanguageService.tr('الإجمالي', 'Total'),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: ThemeService.text(context),
                                ),
                              ),
                              Text(
                                hide ? '****' : fmt.format(_cartTotal),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 22,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pop(c);
                              _checkout();
                            },
                            icon: const Icon(Icons.payment_rounded,
                                color: Colors.white),
                            label: Text(
                              LanguageService.tr(
                                  'متابعة الدفع', 'Proceed to Payment'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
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
            backgroundColor: ThemeService.surface(context),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: Text(
              LanguageService.tr('اختر السيريالات', 'Select Serials'),
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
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
                      Text(
                        '${p.name} ($qtyNeeded)',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: p.serials.map((s) {
                          final isSelected =
                              chosen[pid]?.contains(s) ?? false;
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
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary
                                    : ThemeService.surface(context),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.primary),
                              ),
                              child: Text(
                                s,
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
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
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(LanguageService.tr('إلغاء', 'Cancel')),
              ),
              ElevatedButton(
                onPressed: () {
                  for (final pid in serialProducts) {
                    if ((chosen[pid]?.length ?? 0) != _cart[pid]) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(LanguageService.tr(
                            'اختر عدد السيريالات المطلوبة!',
                            'Select the required number of serials!')),
                      ));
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
      setState(() {
        _cart.clear();
        _loadData();
      });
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
        final fmt = NumberFormat.currency(
          symbol: LanguageService.tr('ج', 'EGP'),
          decimalDigits: 0,
          locale: 'en_US',
        );
        final filtered = _products
            .where((p) =>
                p.name.contains(_search) || p.barcode.contains(_search))
            .toList();

        return Scaffold(
          backgroundColor: ThemeService.bg(context),
          appBar: AppBar(
            title: Text(
              LanguageService.tr('الكاشير', 'Cashier'),
              style: TextStyle(
                color: ThemeService.text(context),
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            actions: [
              IconButton(
                icon: Icon(
                  hide
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: ThemeService.text(context),
                ),
                onPressed: () => PrivacyService.toggle(),
              ),
              IconButton(
                icon: const Icon(Icons.assignment_return_rounded,
                    color: AppColors.primary, size: 24),
                tooltip: LanguageService.tr('مرتجع', 'Return'),
                onPressed: _showReturn,
              ),
              IconButton(
                icon: const Icon(Icons.qr_code_scanner_rounded,
                    color: AppColors.primary, size: 24),
                onPressed: _openScanner,
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  style: TextStyle(
                      color: ThemeService.text(context), fontSize: 14),
                  onChanged: (v) => setState(() => _search = v),
                  decoration: InputDecoration(
                    hintText: LanguageService.tr(
                        'بحث بالاسم أو الباركود...',
                        'Search by name or barcode...'),
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: AppColors.primary),
                  ),
                ),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 1.15,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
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
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        decoration: BoxDecoration(
                          color: ThemeService.surface(context),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: inCart > 0
                                ? AppColors.primary
                                : ThemeService.border(context),
                            width: inCart > 0 ? 2 : 1,
                          ),
                          boxShadow: inCart > 0
                              ? [
                                  BoxShadow(
                                    color: AppColors.primary.withOpacity(0.25),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : null,
                        ),
                        child: Stack(
                          children: [
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: AppColors.primary
                                            .withOpacity(0.14),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.inventory_2_rounded,
                                        size: 22,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      p.name,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: ThemeService.text(context),
                                        fontSize: 12.5,
                                      ),
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      hide ? '****' : fmt.format(p.sellPrice),
                                      style: const TextStyle(
                                        color: AppColors.success,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${LanguageService.tr('متاح:', 'Avail:')} $qty',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color:
                                            ThemeService.textMuted(context),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (inCart > 0)
                              Positioned(
                                top: 6,
                                right: 6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(10),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primary
                                            .withOpacity(0.5),
                                        blurRadius: 6,
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    '$inCart',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (_cart.isNotEmpty)
                GestureDetector(
                  onTap: _showCartSheet,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF14C8B8), Color(0xFF0A8E82)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(24)),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.4),
                          blurRadius: 20,
                          offset: const Offset(0, -4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: AppColors.gold,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '$_cartCount',
                              style: const TextStyle(
                                color: AppColors.bg,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                LanguageService.tr(
                                    'الإجمالي', 'Total'),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                hide ? '****' : fmt.format(_cartTotal),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.gold,
                            foregroundColor: AppColors.bg,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                          ),
                          onPressed: _checkout,
                          child: Text(
                            LanguageService.tr('دفع', 'Pay'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
