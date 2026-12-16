import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/privacy_service.dart';
import '../../core/services/theme_service.dart';
import '../../core/theme/page_transitions.dart';
import '../../data/models/product.dart';
import '../../data/models/customer.dart';
import '../../data/models/wallet.dart';
import '../auth/lock_screen.dart';
import '../network/network_screen.dart';
import '../wallets/wallets_screen.dart';
import '../sales/sales_screen.dart';
import '../machines/machines_screen.dart';
import '../customers/customers_screen.dart';
import '../inventory/inventory_screen.dart';
import '../expenses/expenses_screen.dart';
import '../audit/audit_log_screen.dart';
import '../notifications/notifications_screen.dart';
import '../reports/reports_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  bool _hide = false;
  double _totalAssets = 0.0;
  int _alertsCount = 0;
  List<String> _favorites = [];
  double _todaySales = 0.0;
  double _todayExpenses = 0.0;
  double _todayProfit = 0.0;

  late final AnimationController _bgCtrl;

  final List<Map<String, dynamic>> _allServicesData = [
    {'id': 'sales', 'title': 'المبيعات', 'titleEn': 'Sales', 'icon': Icons.storefront, 'color': Color(0xFF0F766E), 'screen': const SalesScreen()},
    {'id': 'wallets', 'title': 'المحافظ', 'titleEn': 'Wallets', 'icon': Icons.account_balance_wallet, 'color': Color(0xFF0E7490), 'screen': const WalletsScreen()},
    {'id': 'network', 'title': 'الشبكة', 'titleEn': 'Network', 'icon': Icons.wifi, 'color': Color(0xFF0891B2), 'screen': const NetworkScreen()},
    {'id': 'machines', 'title': 'المكن', 'titleEn': 'Machines', 'icon': Icons.point_of_sale, 'color': Color(0xFF0D9488), 'screen': const MachinesScreen()},
    {'id': 'customers', 'title': 'العملاء', 'titleEn': 'Customers', 'icon': Icons.people, 'color': Color(0xFF155E75), 'screen': const CustomersScreen()},
    {'id': 'inventory', 'title': 'المخزون', 'titleEn': 'Inventory', 'icon': Icons.inventory_2, 'color': Color(0xFF0F766E), 'screen': const InventoryScreen()},
    {'id': 'expenses', 'title': 'المصروفات', 'titleEn': 'Expenses', 'icon': Icons.money_off, 'color': Color(0xFFBE123C), 'screen': const ExpensesScreen()},
    {'id': 'reports', 'title': 'التقارير', 'titleEn': 'Reports', 'icon': Icons.bar_chart, 'color': Color(0xFF0D9488), 'screen': const ReportsScreen()},
    {'id': 'audit', 'title': 'سجل التعديلات', 'titleEn': 'Audit Log', 'icon': Icons.history, 'color': Color(0xFF475569), 'screen': const AuditLogScreen()},
  ];

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();
    loadData();
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    super.dispose();
  }

  Future<void> loadData() async {
    final sp = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _totalAssets = DbService.getTotalAssets();
      _alertsCount = DbService.getAlerts().length;
      _favorites = sp.getStringList('fav_services') ?? ['sales', 'network', 'wallets'];
      _todaySales = _calcTodaySales();
      _todayExpenses = _calcTodayExpenses();
      _todayProfit = _todaySales - _todayExpenses;
    });
  }

  double _calcTodaySales() {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    double total = 0.0;
    if (Hive.isBoxOpen('transactions')) {
      for (final t in Hive.box('transactions').values) {
        final date = (t['date'] ?? '').toString();
        if (date.startsWith(today) && t['type'] == 'SALE') {
          total += (t['amount'] as num?)?.toDouble() ?? 0.0;
        }
      }
    }
    return total;
  }

  double _calcTodayExpenses() {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    double total = 0.0;
    for (final e in DbService.getExpenses()) {
      if (e.date.startsWith(today)) total += e.amount;
    }
    return total;
  }

  void _showAssetsBreakdown() {
    final breakdown = DbService.getAssetsBreakdown();
    final fmt = NumberFormat('#,##0', 'en_US');
    showModalBottomSheet(
      context: context,
      backgroundColor: ThemeService.bg(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(LanguageService.tr('تفاصيل الأصول', 'Assets Breakdown'), style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: ThemeService.text(context))),
            const SizedBox(height: 16),
            ...breakdown.entries.map((e) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(e.key, style: TextStyle(fontSize: 16, color: ThemeService.text(context))),
                  Text(
                    PrivacyService.hide.value || _hide ? '****' : '${fmt.format(e.value)} ${LanguageService.tr('ج', 'EGP')}',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: ThemeService.text(context)),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  void _openSearch() {
    final searchCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      backgroundColor: ThemeService.bg(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) {
        return StatefulBuilder(
          builder: (context, setSt) {
            final q = searchCtrl.text.trim();

            final products = q.isEmpty ? <Product>[] : DbService.searchProducts(q);
            final customers = q.isEmpty ? <Customer>[] : DbService.searchCustomers(q);
            final wallets = q.isEmpty ? <Wallet>[] : DbService.searchWallets(q);

            return Padding(
              padding: EdgeInsets.only(
                left: 16, right: 16, top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(LanguageService.tr('بحث', 'Search'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark)),
                      const Spacer(),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(c)),
                    ],
                  ),
                  TextField(
                    controller: searchCtrl,
                    autofocus: true,
                    onChanged: (v) => setSt(() {}),
                    decoration: InputDecoration(
                      hintText: LanguageService.tr('ابحث عن منتج / عميل / محفظة...', 'Search product / customer / wallet...'),
                      prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                      filled: true,
                      fillColor: AppColors.cardMint,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (q.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(LanguageService.tr('اكتب اسم منتج أو عميل أو محفظة', 'Type a product, customer or wallet'), style: const TextStyle(color: AppColors.textLight)),
                    )
                  else if (products.isEmpty && customers.isEmpty && wallets.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(LanguageService.tr('لا يوجد نتائج', 'No results'), style: const TextStyle(color: AppColors.textLight)),
                    )
                  else
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          if (products.isNotEmpty) ...[
                            Align(alignment: Alignment.centerRight, child: Padding(padding: const EdgeInsets.only(top: 8, bottom: 4), child: Text(LanguageService.tr('منتجات', 'Products'), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark)))),
                            ...products.map((p) => ListTile(
                              leading: const CircleAvatar(backgroundColor: AppColors.cardMint, child: Icon(Icons.inventory_2, color: AppColors.primary)),
                              title: Text(p.name, style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)),
                              subtitle: Text('${LanguageService.tr('سعر:', 'Price:')} ${p.sellPrice} ${LanguageService.tr('ج', 'EGP')} | ${LanguageService.tr('متاح:', 'Available:')} ${p.qty}', style: const TextStyle(color: AppColors.textLight)),
                              onTap: () {
                                Navigator.pop(c);
                                Navigator.push(context, SmoothPageRoute(page: const InventoryScreen()));
                              },
                            )),
                          ],
                          if (customers.isNotEmpty) ...[
                            Align(alignment: Alignment.centerRight, child: Padding(padding: const EdgeInsets.only(top: 8, bottom: 4), child: Text(LanguageService.tr('عملاء', 'Customers'), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark)))),
                            ...customers.map((cu) => ListTile(
                              leading: const CircleAvatar(backgroundColor: AppColors.cardMint, child: Icon(Icons.person, color: AppColors.primary)),
                              title: Text(cu.name, style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)),
                              subtitle: Text('${LanguageService.tr('عليه:', 'Owes:')} ${cu.remaining} ${LanguageService.tr('ج', 'EGP')}', style: const TextStyle(color: AppColors.textLight)),
                              onTap: () {
                                Navigator.pop(c);
                                Navigator.push(context, SmoothPageRoute(page: const CustomersScreen()));
                              },
                            )),
                          ],
                          if (wallets.isNotEmpty) ...[
                            Align(alignment: Alignment.centerRight, child: Padding(padding: const EdgeInsets.only(top: 8, bottom: 4), child: Text(LanguageService.tr('محافظ', 'Wallets'), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark)))),
                            ...wallets.map((w) => ListTile(
                              leading: const CircleAvatar(backgroundColor: AppColors.cardMint, child: Icon(Icons.account_balance_wallet, color: AppColors.primary)),
                              title: Text(w.name, style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)),
                              subtitle: Text('${LanguageService.tr('رصيد:', 'Balance:')} ${w.balance} ${LanguageService.tr('ج', 'EGP')}', style: const TextStyle(color: AppColors.textLight)),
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
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat('#,##0', 'en_US');
    final favoriteServices = _allServicesData.where((s) => _favorites.contains(s['id'])).toList();
    final size = MediaQuery.of(context).size;
    final isHide = _hide || PrivacyService.hide.value;

    return Scaffold(
      backgroundColor: ThemeService.bg(context),
      body: Stack(
        children: [
          Container(color: ThemeService.bg(context)),
          AnimatedBuilder(
            animation: _bgCtrl,
            builder: (context, _) {
              final t = _bgCtrl.value * 2 * math.pi;
              return Stack(
                children: [
                  Positioned(
                    left: -80 + math.sin(t) * 20,
                    top: -60 + math.cos(t * 0.7) * 12,
                    child: Container(
                      width: size.width + 160, height: 220,
                      decoration: BoxDecoration(color: AppColors.primaryLight.withOpacity(0.35), borderRadius: BorderRadius.circular(120)),
                    ),
                  ),
                  Positioned(
                    left: -60 + math.cos(t * 0.8) * 18,
                    top: size.height * 0.55 + math.sin(t * 0.6) * 16,
                    child: Container(
                      width: size.width + 120, height: 180,
                      decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.18), borderRadius: BorderRadius.circular(110)),
                    ),
                  ),
                  ...[
                    {'l': 0.12, 't': 0.18, 's': 26.0, 'sp': 1.0},
                    {'l': 0.82, 't': 0.30, 's': 18.0, 'sp': 1.4},
                    {'l': 0.68, 't': 0.62, 's': 32.0, 'sp': 0.8},
                    {'l': 0.18, 't': 0.72, 's': 20.0, 'sp': 1.2},
                    {'l': 0.88, 't': 0.78, 's': 14.0, 'sp': 1.6},
                  ].map((b) {
                    final tt = _bgCtrl.value * 2 * math.pi * (b['sp'] as double);
                    return Positioned(
                      left: size.width * (b['l'] as double) + math.cos(tt) * 12,
                      top: size.height * (b['t'] as double) + math.sin(tt) * 18,
                      child: Container(
                        width: b['s'] as double, height: b['s'] as double,
                        decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.22), shape: BoxShape.circle),
                      ),
                    );
                  }).toList(),
                ],
              );
            },
          ),
          SafeArea(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async => loadData(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.primary, width: 1.5)),
                                child: ClipRRect(borderRadius: BorderRadius.circular(50), child: Image.asset('assets/images/logo.png', height: 35, width: 35, fit: BoxFit.cover)),
                              ),
                              const SizedBox(width: 12),
                              const Text('Fazlaka', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textDark)),
                            ],
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.logout, color: AppColors.textDark),
                                onPressed: () async {
                                  await DbService.setAppLocked(true);
                                  if (context.mounted) {
                                    Navigator.pushAndRemoveUntil(context, SmoothPageRoute(page: const LockScreen()), (route) => false);
                                  }
                                },
                              ),
                              IconButton(icon: Icon(_hide ? Icons.visibility_off : Icons.visibility, color: AppColors.textDark), onPressed: () => setState(() => _hide = !_hide)),
                              Stack(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.notifications, color: AppColors.textDark, size: 28),
                                    onPressed: () async {
                                      await Navigator.push(context, SmoothPageRoute(page: const NotificationsScreen()));
                                      loadData();
                                    },
                                  ),
                                  if (_alertsCount > 0)
                                    Positioned(
                                      right: 6, top: 6,
                                      child: Container(padding: const EdgeInsets.all(4), decoration: const BoxDecoration(color: AppColors.error, shape: BoxShape.circle), child: Text('$_alertsCount', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold))),
                                    )
                                ],
                              ),
                            ],
                          )
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: _showAssetsBreakdown,
                      child: Container(
                        margin: const EdgeInsets.all(16),
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(LanguageService.tr('إجمالي الأصول', 'Total Assets'), style: const TextStyle(color: Colors.white70, fontSize: 16)),
                            const SizedBox(height: 8),
                            Text(
                              isHide ? '****' : '${formatter.format(_totalAssets)} ${LanguageService.tr('ج', 'EGP')}',
                              style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            const Text('Fazlaka Master', style: TextStyle(color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                    // الكاش في الدرج
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: ThemeService.card(context),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: ThemeService.border(context)),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(backgroundColor: AppColors.cardMint, child: Icon(Icons.payments, color: AppColors.primary)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(LanguageService.tr('الكاش في الدرج', 'Cash in Drawer'), style: TextStyle(fontWeight: FontWeight.bold, color: ThemeService.text(context), fontSize: 16)),
                          ),
                          Text(
                            isHide ? '****' : '${formatter.format(DbService.getCash())} ${LanguageService.tr('ج', 'EGP')}',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 18),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // ملخص اليوم
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: ThemeService.card(context),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: ThemeService.border(context)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(LanguageService.tr('ملخص اليوم', 'Today\'s Summary'), style: TextStyle(fontWeight: FontWeight.bold, color: ThemeService.text(context), fontSize: 16)),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Column(
                                children: [
                                  Text(LanguageService.tr('مبيعات', 'Sales'), style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
                                  Text(isHide ? '****' : formatter.format(_todaySales), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.success, fontSize: 14)),
                                ],
                              ),
                              Column(
                                children: [
                                  Text(LanguageService.tr('مصروفات', 'Expenses'), style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
                                  Text(isHide ? '****' : formatter.format(_todayExpenses), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.error, fontSize: 14)),
                                ],
                              ),
                              Column(
                                children: [
                                  Text(LanguageService.tr('صافي', 'Net'), style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
                                  Text(isHide ? '****' : formatter.format(_todayProfit), style: TextStyle(fontWeight: FontWeight.bold, color: _todayProfit >= 0 ? AppColors.success : AppColors.error, fontSize: 14)),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: GestureDetector(
                        onTap: _openSearch,
                        child: AbsorbPointer(
                          child: TextField(
                            style: const TextStyle(color: AppColors.textDark),
                            decoration: InputDecoration(
                              hintText: LanguageService.tr('ابحث عن منتج / عميل / محفظة...', 'Search product / customer / wallet...'), hintStyle: const TextStyle(color: AppColors.textDark),
                              prefixIcon: const Icon(Icons.search, color: AppColors.primary), filled: true, fillColor: AppColors.cardMint,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          _buildBigBtn(LanguageService.tr('الشبكة', 'Network'), Icons.wifi, AppColors.petrolSoft, () async { await Navigator.push(context, SmoothPageRoute(page: const NetworkScreen())); loadData(); }),
                          const SizedBox(width: 12),
                          _buildBigBtn(LanguageService.tr('المحافظ', 'Wallets'), Icons.account_balance_wallet, AppColors.primary, () async { await Navigator.push(context, SmoothPageRoute(page: const WalletsScreen())); loadData(); }),
                          const SizedBox(width: 12),
                          _buildBigBtn(LanguageService.tr('المبيعات', 'Sales'), Icons.storefront, AppColors.textDark, () async { await Navigator.push(context, SmoothPageRoute(page: const SalesScreen())); loadData(); }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Align(alignment: Alignment.centerRight, child: Text(LanguageService.tr('الفئات المفضلة', 'Favorite Services'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: ThemeService.text(context))))),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: GridView.builder(
                        shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 0.85),
                        itemCount: favoriteServices.length,
                        itemBuilder: (context, index) {
                          final s = favoriteServices[index];
                          return InkWell(
                            onTap: () async { await Navigator.push(context, SmoothPageRoute(page: s['screen'])); loadData(); },
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              decoration: BoxDecoration(color: ThemeService.card(context), borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.primary.withOpacity(0.3))),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CircleAvatar(backgroundColor: (s['color'] as Color).withOpacity(0.15), child: Icon(s['icon'], color: s['color'])),
                                  const SizedBox(height: 8),
                                  Text(LanguageService.tr(s['title'] ?? '', s['titleEn'] ?? s['title'] ?? ''), style: TextStyle(fontWeight: FontWeight.bold, color: ThemeService.text(context), fontSize: 12)),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBigBtn(String title, IconData icon, Color color, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap, borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 90, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 32),
              const SizedBox(height: 8),
              Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}
