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
import '../notifications/notifications_screen.dart';

class DashboardScreen extends StatefulWidget {
  final ValueChanged<int>? onSelectTab;

  const DashboardScreen({super.key, this.onSelectTab});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _hide = false;
  double _totalAssets = 0.0;
  int _alertsCount = 0;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _loadData() {
    if (!mounted) return;
    setState(() {
      _totalAssets = DbService.getTotalAssets();
      _alertsCount = DbService.getAlerts().length;
    });
  }

  Future<void> _go(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _loadData();
  }

  void _openTab(int index) {
    if (widget.onSelectTab != null) {
      widget.onSelectTab!(index);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('استخدم شريط التنقل السفلي للانتقال للتبويب')),
      );
    }
  }

  void _onSearch(String q) {
    final s = q.trim().toLowerCase();
    if (s.isEmpty) return;

    if (s.contains('شبكة') || s.contains('نت') || s.contains('network')) {
      _go(const NetworkScreen());
    } else if (s.contains('محفظ') || s.contains('wallet')) {
      _go(const WalletsScreen());
    } else if (s.contains('بيع') || s.contains('مبيعات') || s.contains('sales')) {
      _go(const SalesScreen());
    } else if (s.contains('مكن') || s.contains('فوري') || s.contains('machine')) {
      _go(const MachinesScreen());
    } else if (s.contains('عميل') || s.contains('customer')) {
      _go(const CustomersScreen());
    } else if (s.contains('مخزون') || s.contains('inventory')) {
      _go(const InventoryScreen());
    } else if (s.contains('مصروف') || s.contains('expense')) {
      _go(const ExpensesScreen());
    } else if (s.contains('تقرير') || s.contains('report')) {
      _openTab(2);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('لم يتم العثور على قسم مطابق لـ: $q')),
      );
    }
  }

  void _showAssetsBreakdown() {
    final breakdown = DbService.getAssetsBreakdown();
    final fmt = NumberFormat.currency(symbol: 'ج', decimalDigits: 0);

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (c) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'تفاصيل الأصول',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            ...breakdown.entries.map(
              (e) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      e.key,
                      style: const TextStyle(fontSize: 16, color: AppColors.primary),
                    ),
                    Text(
                      fmt.format(e.value),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.gold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(
      symbol: 'ج',
      decimalDigits: 0,
      locale: 'ar_EG',
    );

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
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(
                          'assets/images/logo.png',
                          height: 36,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.hub_rounded,
                            color: AppColors.primary,
                            size: 32,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: Icon(
                              _hide ? Icons.visibility_off : Icons.visibility,
                              color: AppColors.primary,
                            ),
                            onPressed: () => setState(() => _hide = !_hide),
                          ),
                          Stack(
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.notifications,
                                  color: AppColors.primary,
                                  size: 28,
                                ),
                                onPressed: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const NotificationsScreen(),
                                    ),
                                  );
                                  _loadData();
                                },
                              ),
                              if (_alertsCount > 0)
                                Positioned(
                                  right: 6,
                                  top: 6,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: AppColors.error,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      '$_alertsCount',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 8),
                          const CircleAvatar(
                            backgroundColor: AppColors.primary,
                            child: Icon(Icons.storefront, color: Colors.white),
                          ),
                        ],
                      ),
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
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.3),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'إجمالي الأصول',
                          style: TextStyle(color: Colors.white70, fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _hide ? '****' : formatter.format(_totalAssets),
                          style: const TextStyle(
                            color: AppColors.gold,
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Fazlaka Master',
                          style: TextStyle(color: Colors.white38, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: _searchCtrl,
                    onSubmitted: _onSearch,
                    decoration: InputDecoration(
                      hintText: 'ابحث عن منتج / عميل / محفظة...',
                      hintStyle: const TextStyle(color: Colors.grey),
                      prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      _buildBigBtn(
                        'الشبكة',
                        Icons.wifi,
                        Colors.cyan,
                        () => _go(const NetworkScreen()),
                      ),
                      const SizedBox(width: 12),
                      _buildBigBtn(
                        'المحافظ',
                        Icons.account_balance_wallet,
                        Colors.deepPurple,
                        () => _go(const WalletsScreen()),
                      ),
                      const SizedBox(width: 12),
                      _buildBigBtn(
                        'المبيعات',
                        Icons.storefront,
                        Colors.green,
                        () => _go(const SalesScreen()),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'الفئات المفضلة',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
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
                      _buildFavBtn(
                        'المكن',
                        Icons.point_of_sale,
                        Colors.orange,
                        () => _go(const MachinesScreen()),
                      ),
                      _buildFavBtn(
                        'العملاء',
                        Icons.people,
                        Colors.blue,
                        () => _go(const CustomersScreen()),
                      ),
                      _buildFavBtn(
                        'المخزون',
                        Icons.inventory_2,
                        Colors.teal,
                        () => _go(const InventoryScreen()),
                      ),
                      _buildFavBtn(
                        'المصروفات',
                        Icons.money_off,
                        Colors.redAccent,
                        () => _go(const ExpensesScreen()),
                      ),
                      _buildFavBtn(
                        'التقارير',
                        Icons.bar_chart,
                        Colors.amber,
                        () => _openTab(2),
                      ),
                      _buildFavBtn(
                        'سجل التعديلات',
                        Icons.history,
                        Colors.blueGrey,
                        () => _go(const AuditLogScreen()),
                      ),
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

  Widget _buildBigBtn(
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 90,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 32),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFavBtn(
    String title,
    IconData icon,
    Color iconColor,
    VoidCallback onTap,
  ) {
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
            CircleAvatar(
              backgroundColor: iconColor.withValues(alpha: 0.1),
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
