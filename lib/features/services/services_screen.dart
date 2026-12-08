import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_colors.dart';
import '../sales/sales_screen.dart';
import '../wallets/wallets_screen.dart';
import '../network/network_screen.dart';
import '../machines/machines_screen.dart';
import '../customers/customers_screen.dart';
import '../inventory/inventory_screen.dart';
import '../expenses/expenses_screen.dart';
import '../reports/reports_screen.dart';
import '../audit/audit_log_screen.dart';
import '../settings/settings_screen.dart';

class ServiceItem {
  final String id;
  final String title;
  final IconData icon;
  final Color color;
  final Widget page;
  ServiceItem({required this.id, required this.title, required this.icon, required this.color, required this.page});
}

class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key});
  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  List<String> _favorites = [];
  final List<ServiceItem> _allServices = [
    ServiceItem(id: 'sales', title: 'المبيعات', icon: Icons.storefront, color: Colors.green, page: const SalesScreen()),
    ServiceItem(id: 'wallets', title: 'المحافظ', icon: Icons.account_balance_wallet, color: Colors.purple, page: const WalletsScreen()),
    ServiceItem(id: 'network', title: 'الشبكة', icon: Icons.wifi, color: Colors.cyan, page: const NetworkScreen()),
    ServiceItem(id: 'machines', title: 'المكن', icon: Icons.point_of_sale, color: Colors.orange, page: const MachinesScreen()),
    ServiceItem(id: 'customers', title: 'العملاء', icon: Icons.people, color: Colors.blue, page: const CustomersScreen()),
    ServiceItem(id: 'inventory', title: 'المخزون', icon: Icons.inventory_2, color: Colors.teal, page: const InventoryScreen()),
    ServiceItem(id: 'expenses', title: 'المصروفات', icon: Icons.money_off, color: Colors.redAccent, page: const ExpensesScreen()),
    ServiceItem(id: 'reports', title: 'التقارير', icon: Icons.bar_chart, color: Colors.amber, page: const ReportsScreen()),
    ServiceItem(id: 'audit', title: 'سجل التعديلات', icon: Icons.history, color: Colors.blueGrey, page: const AuditLogScreen()),
    ServiceItem(id: 'settings', title: 'الإعدادات', icon: Icons.settings, color: Colors.grey, page: const SettingsScreen()),
  ];

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final sp = await SharedPreferences.getInstance();
    setState(() {
      _favorites = sp.getStringList('fav_services') ?? ['sales', 'network', 'wallets']; // الافتراضي
    });
  }

  Future<void> _toggleFavorite(String id) async {
    final sp = await SharedPreferences.getInstance();
    setState(() {
      if (_favorites.contains(id)) {
        _favorites.remove(id);
      } else {
        _favorites.add(id);
      }
    });
    await sp.setStringList('fav_services', _favorites);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('كل الخدمات')),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 0.85),
        itemCount: _allServices.length,
        itemBuilder: (context, index) {
          final service = _allServices[index];
          final isFav = _favorites.contains(service.id);

          return Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
            child: Stack(
              children: [
                InkWell(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => service.page)),
                  borderRadius: BorderRadius.circular(16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(backgroundColor: service.color.withOpacity(0.1), child: Icon(service.icon, color: service.color, size: 28)),
                      const SizedBox(height: 8),
                      Text(service.title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 12)),
                    ],
                  ),
                ),
                Positioned(
                  top: 4, right: 4,
                  child: IconButton(
                    icon: Icon(isFav ? Icons.star : Icons.star_border, color: isFav ? Colors.amber : Colors.grey, size: 20),
                    onPressed: () => _toggleFavorite(service.id),
                  ),
                )
              ],
            ),
          );
        },
      ),
    );
  }
}
