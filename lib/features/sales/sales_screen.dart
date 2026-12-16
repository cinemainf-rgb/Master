import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/printer_service.dart';
import '../../data/models/product.dart';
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
    if (p.trackSerial) {
      if (p.serials.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('لا يوجد سيريالات متاحة!', 'No serials available!')), backgroundColor: AppColors.error));
        return;
      }
      setState(() => _cart[p.id] = (_cart[p.id] ?? 0) + 1);
      return;
    }
    if (p.qty <= (_cart[p.id] ?? 0)) return;
    setState(() => _cart[p.id] = (_cart[p.id] ?? 0) + 1);
  }

  void _openScanner() async {
    final scannedCode = await Navigator.push(context, MaterialPageRoute(builder: (c) => const BarcodeScannerScreen()));
    if (scannedCode != null && scannedCode is String) {
      // ابحث بالباركود أو السيريال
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
            backgroundColor: Colors.white,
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
                                color: isSelected ? AppColors.primary : Colors.white,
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

  void _checkout() async {
    final fmt = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0, locale: 'en_US');
    final soldSerials = await _pickSerials();
    if (soldSerials == null) return;

    String payMethod = LanguageService.tr('كاش', 'Cash');
    String? selectedWalletId;
    String? selectedCustomerId;
    double discount = 0;
    final discountCtrl = TextEditingController(text: '0');
    final wallets = DbService.getWallets();
    final customers = DbService.getCustomers();

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (context, setSt) {
          double finalTotal = _cartTotal - discount;
          if (finalTotal < 0) finalTotal = 0;

          return AlertDialog(
            backgroundColor: Colors.white,
            title: Text(LanguageService.tr('تأكيد الدفع', 'Confirm Payment'), style: const TextStyle(color: AppColors.primary)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${LanguageService.tr('الإجمالي:', 'Total:')} ${fmt.format(_cartTotal)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: discountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: LanguageService.tr('الخصم', 'Discount')),
                    onChanged: (v) => setSt(() => discount = double.tryParse(v) ?? 0),
                  ),
                  if (discount > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text('${LanguageService.tr('المطلوب بعد الخصم:', 'Due after discount:')} ${fmt.format(finalTotal)}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.success, fontSize: 16)),
                    ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: payMethod,
                    decoration: InputDecoration(labelText: LanguageService.tr('طريقة الدفع', 'Payment Method')),
                    items: [
                      DropdownMenuItem(value: LanguageService.tr('كاش', 'Cash'), child: Text(LanguageService.tr('كاش', 'Cash'))),
                      DropdownMenuItem(value: LanguageService.tr('محفظة', 'Wallet'), child: Text(LanguageService.tr('محفظة', 'Wallet'))),
                      DropdownMenuItem(value: LanguageService.tr('أجل', 'Credit'), child: Text(LanguageService.tr('أجل', 'Credit'))),
                    ],
                    onChanged: (v) => setSt(() => payMethod = v!),
                  ),
                  const SizedBox(height: 12),
                  if (payMethod == LanguageService.tr('محفظة', 'Wallet'))
                    DropdownButtonFormField<String>(
                      value: selectedWalletId,
                      decoration: InputDecoration(labelText: LanguageService.tr('اختر المحفظة', 'Select Wallet')),
                      items: wallets.map((w) => DropdownMenuItem(value: w.id, child: Text(w.name))).toList(),
                      onChanged: (v) => setSt(() => selectedWalletId = v),
                    ),
                  if (payMethod == LanguageService.tr('أجل', 'Credit'))
                    DropdownButtonFormField<String>(
                      value: selectedCustomerId,
                      decoration: InputDecoration(labelText: LanguageService.tr('اختر العميل', 'Select Customer')),
                      items: customers.map((cu) => DropdownMenuItem(value: cu.id, child: Text(cu.name))).toList(),
                      onChanged: (v) => setSt(() => selectedCustomerId = v),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c), child: Text(LanguageService.tr('إلغاء', 'Cancel'))),
              ElevatedButton(
                onPressed: () async {
                  if (payMethod == LanguageService.tr('محفظة', 'Wallet') && selectedWalletId == null) {
                    if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(LanguageService.tr('اختر المحفظة!', 'Select wallet!')), backgroundColor: AppColors.error));
                    return;
                  }
                  if (payMethod == LanguageService.tr('أجل', 'Credit') && selectedCustomerId == null) {
                    if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(LanguageService.tr('اختر العميل!', 'Select customer!')), backgroundColor: AppColors.error));
                    return;
                  }

                  final err = await DbService.processSale(
                    _cart,
                    payMethod,
                    finalTotal,
                    _cartProfit,
                    walletId: selectedWalletId,
                    customerId: selectedCustomerId,
                    discount: discount,
                    soldSerials: soldSerials,
                  );
                  if (err != null) {
                    if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(err), backgroundColor: AppColors.error));
                    return;
                  }

                  final items = _cart.entries.map((e) {
                    final p = _products.firstWhere((el) => el.id == e.key);
                    final serialList = soldSerials[p.id];
                    return {
                      'name': serialList != null && serialList.isNotEmpty ? '${p.name} [${serialList.join(",")}]' : p.name,
                      'qty': e.value,
                      'price': p.sellPrice,
                    };
                  }).toList();

                  await PrinterService.printReceipt(
                    storeName: 'FAZLAKA',
                    items: items,
                    total: finalTotal,
                    date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
                  );

                  setState(() { _cart.clear(); _loadData(); });
                  if (c.mounted) Navigator.pop(c);
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('تمت العملية وطباعة الفاتورة ✅', 'Sale & print completed ✅')), backgroundColor: AppColors.success));
                },
                child: Text(LanguageService.tr('دفع وطباعة', 'Pay & Print')),
              )
            ],
          );
        },
      ),
    );
  }

  void _showReturnDialog() {
    Product? selectedProduct;
    int qty = 1;
    double total = 0;
    String payMethod = LanguageService.tr('كاش', 'Cash');
    String? selectedWalletId;
    String? selectedCustomerId;
    final List<String> returnSerials = [];
    final wallets = DbService.getWallets();
    final customers = DbService.getCustomers();

    showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (context, setSt) {
          return AlertDialog(
            backgroundColor: Colors.white,
            title: Text(LanguageService.tr('مرتجع', 'Return'), style: const TextStyle(color: AppColors.primary)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<Product>(
                    value: selectedProduct,
                    decoration: InputDecoration(labelText: LanguageService.tr('اختر المنتج', 'Select Product')),
                    items: _products.map((p) => DropdownMenuItem(value: p, child: Text(p.name))).toList(),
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
                  if (selectedProduct != null && !selectedProduct!.trackSerial) ...[
                    TextField(
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: LanguageService.tr('الكمية', 'Quantity')),
                      onChanged: (v) {
                        setSt(() {
                          qty = int.tryParse(v) ?? 1;
                          total = (selectedProduct?.sellPrice ?? 0) * qty;
                        });
                      },
                    ),
                  ],
                  if (selectedProduct != null && selectedProduct!.trackSerial) ...[
                    Text(LanguageService.tr('اكتب السيريالات المرتجعة (واحد في كل مرة)', 'Enter returned serials (one at a time)'), style: const TextStyle(fontSize: 12, color: AppColors.textLight)),
                    const SizedBox(height: 6),
                    TextField(
                      decoration: InputDecoration(labelText: LanguageService.tr('السيريال', 'Serial')),
                      onSubmitted: (v) {
                        final s = v.trim();
                        if (s.isEmpty) return;
                        setSt(() {
                          if (!returnSerials.contains(s)) returnSerials.add(s);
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
                          children: returnSerials.map((s) => Chip(
                            label: Text(s, style: const TextStyle(fontSize: 11)),
                            onDeleted: () => setSt(() {
                              returnSerials.remove(s);
                              qty = returnSerials.length;
                              total = (selectedProduct?.sellPrice ?? 0) * qty;
                            }),
                          )).toList(),
                        ),
                      ),
                  ],
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: payMethod,
                    decoration: InputDecoration(labelText: LanguageService.tr('طريقة الاسترداد', 'Refund Method')),
                    items: [
                      DropdownMenuItem(value: LanguageService.tr('كاش', 'Cash'), child: Text(LanguageService.tr('كاش', 'Cash'))),
                      DropdownMenuItem(value: LanguageService.tr('محفظة', 'Wallet'), child: Text(LanguageService.tr('محفظة', 'Wallet'))),
                      DropdownMenuItem(value: LanguageService.tr('أجل', 'Credit'), child: Text(LanguageService.tr('أجل', 'Credit'))),
                    ],
                    onChanged: (v) => setSt(() => payMethod = v!),
                  ),
                  if (payMethod == LanguageService.tr('محفظة', 'Wallet'))
                    DropdownButtonFormField<String>(
                      value: selectedWalletId,
                      decoration: InputDecoration(labelText: LanguageService.tr('اختر المحفظة', 'Select Wallet')),
                      items: wallets.map((w) => DropdownMenuItem(value: w.id, child: Text(w.name))).toList(),
                      onChanged: (v) => setSt(() => selectedWalletId = v),
                    ),
                  if (payMethod == LanguageService.tr('أجل', 'Credit'))
                    DropdownButtonFormField<String>(
                      value: selectedCustomerId,
                      decoration: InputDecoration(labelText: LanguageService.tr('اختر العميل', 'Select Customer')),
                      items: customers.map((cu) => DropdownMenuItem(value: cu.id, child: Text(cu.name))).toList(),
                      onChanged: (v) => setSt(() => selectedCustomerId = v),
                    ),
                  const SizedBox(height: 12),
                  Text('${LanguageService.tr('الإجمالي:', 'Total:')} ${NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), locale: 'en_US').format(total)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c), child: Text(LanguageService.tr('إلغاء', 'Cancel'))),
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
                    if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(err), backgroundColor: AppColors.error));
                    return;
                  }
                  _loadData();
                  if (c.mounted) Navigator.pop(c);
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('تم المرتجع ✅', 'Return completed ✅')), backgroundColor: AppColors.success));
                },
                child: Text(LanguageService.tr('تأكيد المرتجع', 'Confirm Return')),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0, locale: 'en_US');
    final filtered = _products.where((p) => p.name.contains(_search) || p.barcode.contains(_search)).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(LanguageService.tr('الكاشير', 'Cashier')),
        actions: [
          IconButton(
            icon: const Icon(Icons.assignment_return, color: AppColors.primary, size: 28),
            tooltip: LanguageService.tr('مرتجع', 'Return'),
            onPressed: _showReturnDialog,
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
            onChanged: (v) => setState(() => _search = v),
            decoration: InputDecoration(hintText: LanguageService.tr('بحث بالاسم أو الباركود...', 'Search by name or barcode...'), prefixIcon: const Icon(Icons.search))
          ),
        ),
        Expanded(child: GridView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 1.2, crossAxisSpacing: 10, mainAxisSpacing: 10),
          itemCount: filtered.length,
          itemBuilder: (c, i) {
            final p = filtered[i];
            final qty = p.trackSerial ? p.serials.length : p.qty;
            return InkWell(
              onTap: () => _addToCart(p),
              child: Container(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.inventory_2, size: 32, color: AppColors.primary),
                  const SizedBox(height: 8),
                  Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                  Text(fmt.format(p.sellPrice), style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.bold)),
                  Text('${LanguageService.tr('متاح:', 'Available:')} $qty', style: const TextStyle(fontSize: 11, color: AppColors.textLight)),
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
                Text(LanguageService.tr('الإجمالي', 'Total'), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                Text(fmt.format(_cartTotal), style: const TextStyle(color: AppColors.gold, fontSize: 20, fontWeight: FontWeight.bold)),
              ])),
              ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold), onPressed: _checkout, child: Text(LanguageService.tr('دفع', 'Pay'), style: const TextStyle(color: AppColors.primary))),
            ]),
          )
      ]),
    );
  }
}
