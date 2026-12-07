import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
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
import '../notifications/notifications_screen.dart'; // 🌟 ضفنا شاشة التنبيهات

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _hide = false;
  double _totalAssets = 0.0;
  int _alertsCount = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      _totalAssets = DbService.getTotalAssets();
      _alertsCount = DbService.getAlerts().length; // 🌟 بنجيب عدد التنبيهات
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
                // 1. الهيدر
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Fazlaka', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primary)),
                      Row(
                        children: [
                          IconButton(icon: Icon(_hide ? Icons.visibility_off : Icons.visibility, color: AppColors.primary), onPressed: () => setState(() => _hide = !_hide)),
                          
                          // 🌟 زرار التنبيهات
                          Stack(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.notifications, color: AppColors.primary, size: 28),
                                onPressed: () async {
                                  await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()));
                                  _loadData(); // تحديث العداد لما يرجع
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
                          
                          const SizedBox(width: 8),
                          const CircleAvatar(backgroundColor: AppColors.primary, child: Icon(Icons.storefront, color: Colors.white)),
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

                // 4. الأزرار الكبيرة الملونة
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
                  child: GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 3,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.0,
                    children: [
                      _buildFavBtn('المكن', Icons.point_of_sale, Colors.orange, () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const MachinesScreen())); _loadData(); }),
                      _buildFavBtn('العملاء', Icons.people, Colors.blue, () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomersScreen())); _loadData(); }),
                      _buildFavBtn('المخزون', Icons.inventory_2, Colors.teal, () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const InventoryScreen())); _loadData(); }),
                      _buildFavBtn('المصروفات', Icons.money_off, Colors.redAccent, () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpensesScreen())); _loadData(); }),
                      _buildFavBtn('التقارير', Icons.bar_chart, Colors.amber, () {}), 
                      _buildFavBtn('سجل التعديلات', Icons.history, Colors.blueGrey, () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const AuditLogScreen())); }),
                    ],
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

  Widget _buildFavBtn(String title, IconData icon, Color iconColor, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(backgroundColor: iconColor.withOpacity(0.1), child: Icon(icon, color: iconColor)),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
