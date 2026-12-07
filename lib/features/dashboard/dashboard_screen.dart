import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../inventory/inventory_screen.dart';
import '../sales/sales_screen.dart';
import '../customers/customers_screen.dart';
import '../expenses/expenses_screen.dart';
import '../reports/reports_screen.dart';
import '../settings/settings_screen.dart';
import '../wallets/wallets_screen.dart';
import '../audit/audit_log_screen.dart';
import '../network/network_screen.dart';
import '../machines/machines_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  double cash = 0.0;
  bool _hide = false;
  int _currentIndex = 0;
  final _searchCtrl = TextEditingController();

  @override
  void initState() { super.initState(); _loadData(); }
  void _loadData() => setState(() => cash = DbService.getCash());

  Future<void> _go(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _loadData();
  }

  void _onSearch(String q) {
    final s = q.trim();
    if (s.isEmpty) return;
    if (s.contains('شبكة') || s.contains('نت') || s.contains('واي')) _go(const NetworkScreen());
    else if (s.contains('محفظ') || s.contains('كاش') || s.contains('فودافون')) _go(const WalletsScreen());
    else if (s.contains('بيع') || s.contains('مبيعات') || s.contains('كاشير')) _go(const SalesScreen());
    else if (s.contains('مكن') || s.contains('فوري')) _go(const MachinesScreen());
    else if (s.contains('عميل')) _go(const CustomersScreen());
    else if (s.contains('مخزون') || s.contains('منتج')) _go(const InventoryScreen());
    else if (s.contains('مصروف')) _go(const ExpensesScreen());
    else if (s.contains('تقرير')) _go(const ReportsScreen());
    else ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ملقيتش حاجة اسمها: $s')));
  }

  void _showNotifications() {
    showDialog(context: context, builder: (c) => AlertDialog(
      title: const Text('التنبيهات'),
      content: const Text('لا توجد تنبيهات جديدة'),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('تمام'))],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(symbol: 'ج', decimalDigits: 0, locale: 'ar_EG');

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Fazlaka', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 22)),
        actions: [
          IconButton(
            icon: Icon(_hide ? Icons.visibility_off : Icons.visibility, color: AppColors.primary),
            onPressed: () => setState(() => _hide = !_hide),
          ),
          // 🌟 جرس التنبيهات
          Stack(
            children: [
              IconButton(icon: const Icon(Icons.notifications_outlined, color: AppColors.primary, size: 26), onPressed: _showNotifications),
              Positioned(
                right: 10, top: 10,
                child: Container(width: 9, height: 9, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle)),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.only(left: 8, right: 4),
            child: CircleAvatar(backgroundColor: AppColors.primary, child: Icon(Icons.store, color: Colors.white, size: 20)),
          ),
        ],
      ),
      body: _currentIndex == 0
          ? _buildHome(formatter)
          : _currentIndex == 1
              ? _buildServices()
              : _currentIndex == 2
                  ? const ReportsScreen()
                  : const SettingsScreen(),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: Colors.grey,
          selectedFontSize: 12,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'الرئيسية'),
            BottomNavigationBarItem(icon: Icon(Icons.apps_rounded), label: 'خدمات'),
            BottomNavigationBarItem(icon: Icon(Icons.bar_chart_rounded), label: 'تقارير'),
            BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'الحساب'),
          ],
        ),
      ),
    );
  }

  Widget _buildHome(NumberFormat formatter) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 🌟 كارت الخزنة
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('إجمالي السيولة (الخزنة)', style: TextStyle(color: Colors.white70, fontSize: 15)),
                const SizedBox(height: 8),
                Text(_hide ? '****' : formatter.format(cash), style: const TextStyle(color: AppColors.gold, fontSize: 36, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text('Fazlaka Master', style: TextStyle(color: Colors.white54, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 🌟 شريط البحث
          TextField(
            controller: _searchCtrl,
            onSubmitted: _onSearch,
            decoration: InputDecoration(
              hintText: 'ابحث عن منتج / عميل / محفظة...',
              prefixIcon: const Icon(Icons.search, color: AppColors.primary),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          const SizedBox(height: 20),

          // 🌟 التلاتة الملونين: الشبكة - المحافظ - المبيعات
          Row(
            children: [
              Expanded(child: _buildQuickAction('الشبكة', Icons.wifi_rounded, const Color(0xFF06B6D4), () => _go(const NetworkScreen()))),
              const SizedBox(width: 12),
              Expanded(child: _buildQuickAction('المحافظ', Icons.account_balance_wallet_rounded, const Color(0xFF8B5CF6), () => _go(const WalletsScreen()))),
              const SizedBox(width: 12),
              Expanded(child: _buildQuickAction('المبيعات', Icons.storefront_rounded, const Color(0xFF22C55E), () => _go(const SalesScreen()))),
            ],
          ),
          const SizedBox(height: 24),

          const Text('الفئات المفضلة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary)),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.95,
            children: [
              _buildMenu('المكن', Icons.receipt_long_rounded, const Color(0xFFF97316), () => _go(const MachinesScreen())),
              _buildMenu('العملاء', Icons.group_rounded, const Color(0xFF3B82F6), () => _go(const CustomersScreen())),
              _buildMenu('المخزون', Icons.inventory_2_rounded, const Color(0xFF14B8A6), () => _go(const InventoryScreen())),
              _buildMenu('المصروفات', Icons.trending_down_rounded, const Color(0xFFEF4444), () => _go(const ExpensesScreen())),
              _buildMenu('التقارير', Icons.bar_chart_rounded, const Color(0xFFF59E0B), () => _go(const ReportsScreen())),
              _buildMenu('سجل التعديلات', Icons.history_toggle_off_rounded, const Color(0xFF64748B), () => _go(const AuditLogScreen())),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildServices() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('كل الخدمات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary)),
          const SizedBox(height: 12),
          Expanded(
            child: GridView.count(
              crossAxisCount: 3,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.95,
              children: [
                _buildMenu('المبيعات', Icons.storefront_rounded, const Color(0xFF22C55E), () => _go(const SalesScreen())),
                _buildMenu('المحافظ', Icons.account_balance_wallet_rounded, const Color(0xFF8B5CF6), () => _go(const WalletsScreen())),
                _buildMenu('الشبكة', Icons.wifi_rounded, const Color(0xFF06B6D4), () => _go(const NetworkScreen())),
                _buildMenu('المكن', Icons.receipt_long_rounded, const Color(0xFFF97316), () => _go(const MachinesScreen())),
                _buildMenu('العملاء', Icons.group_rounded, const Color(0xFF3B82F6), () => _go(const CustomersScreen())),
                _buildMenu('المخزون', Icons.inventory_2_rounded, const Color(0xFF14B8A6), () => _go(const InventoryScreen())),
                _buildMenu('المصروفات', Icons.trending_down_rounded, const Color(0xFFEF4444), () => _go(const ExpensesScreen())),
                _buildMenu('التقارير', Icons.bar_chart_rounded, const Color(0xFFF59E0B), () => _go(const ReportsScreen())),
                _buildMenu('سجل التعديلات', Icons.history_toggle_off_rounded, const Color(0xFF64748B), () => _go(const AuditLogScreen())),
                _buildMenu('الإعدادات', Icons.tune_rounded, const Color(0xFF334155), () => _go(const SettingsScreen())),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAction(String title, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
        child: Column(
          children: [
            Icon(icon, size: 30, color: Colors.white),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _buildMenu(String title, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle),
              child: Icon(icon, size: 26, color: color),
            ),
            const SizedBox(height: 8),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
