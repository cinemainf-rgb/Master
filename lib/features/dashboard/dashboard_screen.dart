import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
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
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _hide = false;
  double _totalAssets = 0.0;
  int _alertsCount = 0;
  List<String> _favorites = [];

  final List<Map<String, dynamic>> _allServicesData = [
    {'id': 'sales', 'title': 'المبيعات', 'icon': Icons.storefront, 'color': Colors.green, 'screen': const SalesScreen()},
    {'id': 'wallets', 'title': 'المحافظ', 'icon': Icons.account_balance_wallet, 'color': Colors.purple, 'screen': const WalletsScreen()},
    {'id': 'network', 'title': 'الشبكة', 'icon': Icons.wifi, 'color': Colors.cyan, 'screen': const NetworkScreen()},
    {'id': 'machines', 'title': 'المكن', 'icon': Icons.point_of_sale, 'color': Colors.orange, 'screen': const MachinesScreen()},
    {'id': 'customers', 'title': 'العملاء', 'icon': Icons.people, 'color': Colors.blue, 'screen': const CustomersScreen()},
    {'id': 'inventory', 'title': 'المخزون', 'icon': Icons.inventory_2, 'color': Colors.teal, 'screen': const InventoryScreen()},
    {'id': 'expenses', 'title': 'المصروفات', 'icon': Icons.money_off, 'color': Colors.redAccent, 'screen': const ExpensesScreen()},
    {'id': 'reports', 'title': 'التقارير', 'icon': Icons.bar_chart, 'color': Colors.amber, 'screen': const ReportsScreen()},
    {'id': 'audit', 'title': 'سجل التعديلات', 'icon': Icons.history, 'color': Colors.blueGrey, 'screen': const AuditLogScreen()},
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final sp = await SharedPreferences.getInstance();
    setState(() {
      _totalAssets = DbService.getTotalAssets();
      _alertsCount = DbService.getAlerts().length;
      _favorites = sp.getStringList('fav_services') ?? ['sales', 'network', 'wallets'];
    });
  }

  void _showAssetsBreakdown() {
    final breakdown = DbService.getAssetsBreakdown();
    final fmt = NumberFormat.currency(symbol: 'ج', decimalDigits: 0);

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('تفاصيل الأصول', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primary)),
            const SizedBox(height: 16),
            ...breakdown.entries.map((e) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(e.key, style: const TextStyle(fontSize: 16, color: AppColors.primary)),
                  Text(fmt.format(e.value), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.gold)),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(symbol: 'ج', decimalDigits: 0, locale: 'ar_EG');
    final favoriteServices = _allServicesData.where((s) => _favorites.contains(s['id'])).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async => _loadData(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              children: [
                // 1. الهيدر (اللوجو + العين + التنبيهات)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          // 🌟 اللوجو في شكل دائري
                          Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.gold, width: 1.5),
                              boxShadow: [BoxShadow(color: AppColors.gold.withOpacity(0.2), blurRadius: 10)],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(50),
                              child: Image.asset('assets/images/logo.png', height: 35, width: 35, fit: BoxFit.cover),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Text('Fazlaka', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primary)),
                        ],
                      ),
                      Row(
                        children: [
                          IconButton(icon: Icon(_hide ? Icons.visibility_off : Icons.visibility, color: AppColors.primary), onPressed: () => setState(() => _hide = !_hide)),
                          Stack(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.notifications, color: AppColors.primary, size: 28),
                                onPressed: () async {
                                  await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()));
                                  _loadData();
                                },
                              ),
                              if (_alertsCount > 0)
                                Positioned(
                                  right: 6, top: 6,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(color: AppColors.error, shape: BoxShape.circle),
                                    child: Text('$_alertsCount', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                  ),
                                )
                            ],
                          ),
                        ],
                      )
                    ],
                  ),
                ),

                // 2. كارت إجمالي الأصول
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
                        const Text('إجمالي الأصول', style: TextStyle(color: Colors.white70, fontSize: 16)),
                        const SizedBox(height: 8),
                        Text(_hide ? '****' : formatter.format(_totalAssets), style: const TextStyle(color: AppColors.gold, fontSize: 36, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        const Text('Fazlaka Master', style: TextStyle(color: Colors.white38, fontSize: 12)),
                      ],
                    ),
                  ),
                ),

                // 3. شريط البحث
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'ابحث عن منتج / عميل / محفظة...',
                      hintStyle: const TextStyle(color: Colors.grey),
                      prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 4. الأزرار الكبيرة
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      _buildBigBtn('الشبكة', Icons.wifi, Colors.cyan, () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const NetworkScreen())); _loadData(); }),
                      const SizedBox(width: 12),
                      _buildBigBtn('المحافظ', Icons.account_balance_wallet, Colors.deepPurple, () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletsScreen())); _loadData(); }),
                      const SizedBox(width: 12),
                      _buildBigBtn('المبيعات', Icons.storefront, Colors.green, () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const SalesScreen())); _loadData(); }),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // 5. الفئات المفضلة
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Align(alignment: Alignment.centerRight, child: Text('الفئات المفضلة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary))),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 0.85),
                    itemCount: favoriteServices.length,
                    itemBuilder: (context, index) {
                      final s = favoriteServices[index];
                      return InkWell(
                        onTap: () async {
                          await Navigator.push(context, MaterialPageRoute(builder: (_) => s['screen']));
                          _loadData(); 
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircleAvatar(backgroundColor: s['color'].withOpacity(0.1), child: Icon(s['icon'], color: s['color'])),
                              const SizedBox(height: 8),
                              Text(s['title'], style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 12)),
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
    );
  }

  Widget _buildBigBtn(String title, IconData icon, Color color, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 90,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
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
