import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../inventory/inventory_screen.dart';
import '../sales/sales_screen.dart';
import '../customers/customers_screen.dart';
import '../expenses/expenses_screen.dart';
import '../reports/reports_screen.dart';
import '../network/network_screen.dart'; // 🌟
import '../settings/settings_screen.dart'; // 🌟

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  double cash = 0.0;
  bool _hide = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      cash = DbService.getCash();
    });
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(symbol: 'ج', decimalDigits: 0, locale: 'ar_EG');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('الرئيسية', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(_hide ? Icons.visibility_off : Icons.visibility, color: AppColors.primary),
            onPressed: () => setState(() => _hide = !_hide),
          )
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('إجمالي السيولة (الخزنة)', style: TextStyle(color: Colors.white70, fontSize: 16)),
                    const SizedBox(height: 8),
                    Text(_hide ? '****' : formatter.format(cash), style: const TextStyle(color: AppColors.gold, fontSize: 32, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Align(alignment: Alignment.centerRight, child: Text('الأقسام', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary))),
              const SizedBox(height: 12),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.5,
                  children: [
                    _buildMenu('المبيعات', Icons.shopping_cart, () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => const SalesScreen()));
                      _loadData();
                    }),
                    _buildMenu('المخزون', Icons.inventory_2, () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => const InventoryScreen()));
                      _loadData();
                    }),
                    _buildMenu('العملاء', Icons.people, () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomersScreen()));
                      _loadData();
                    }),
                    _buildMenu('المصروفات', Icons.money_off, () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpensesScreen()));
                      _loadData();
                    }),
                    _buildMenu('الشبكة', Icons.router, () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => const NetworkScreen()));
                      _loadData();
                    }),
                    _buildMenu('التقارير', Icons.receipt_long, () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsScreen()));
                      _loadData();
                    }),
                    _buildMenu('الإعدادات', Icons.settings, () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
                      _loadData();
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenu(String title, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32, color: AppColors.primary),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
          ],
        ),
      ),
    );
  }
}
