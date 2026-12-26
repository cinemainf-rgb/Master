import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/language_service.dart';
import '../../core/services/theme_service.dart';
import '../../core/theme/page_transitions.dart';
import '../sales/sales_screen.dart';
import '../wallets/wallets_screen.dart';
import '../network/network_screen.dart';
import '../machines/machines_screen.dart';
import '../customers/customers_screen.dart';
import '../inventory/inventory_screen.dart';
import '../expenses/expenses_screen.dart';
import '../reports/reports_screen.dart';
import '../matches/matches_screen.dart';
import '../audit/audit_log_screen.dart';
import '../settings/settings_screen.dart';

class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key});
  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  List<String> _favorites = [];
  final List<Map<String, dynamic>> _allServices = [
    {'id': 'sales', 'title': 'المبيعات', 'titleEn': 'Sales', 'icon': Icons.storefront, 'color': Colors.green, 'page': const SalesScreen()},
    {'id': 'wallets', 'title': 'المحافظ', 'titleEn': 'Wallets', 'icon': Icons.account_balance_wallet, 'color': Colors.purple, 'page': const WalletsScreen()},
    {'id': 'network', 'title': 'الشبكة', 'titleEn': 'Network', 'icon': Icons.wifi, 'color': Colors.cyan, 'page': const NetworkScreen()},
    {'id': 'machines', 'title': 'المكن', 'titleEn': 'Machines', 'icon': Icons.point_of_sale, 'color': Colors.orange, 'page': const MachinesScreen()},
    {'id': 'customers', 'title': 'العملاء', 'titleEn': 'Customers', 'icon': Icons.people, 'color': Colors.blue, 'page': const CustomersScreen()},
    {'id': 'inventory', 'title': 'المخزون', 'titleEn': 'Inventory', 'icon': Icons.inventory_2, 'color': Colors.teal, 'page': const InventoryScreen()},
    {'id': 'expenses', 'title': 'المصروفات', 'titleEn': 'Expenses', 'icon': Icons.money_off, 'color': Colors.redAccent, 'page': const ExpensesScreen()},
    {'id': 'reports', 'title': 'التقارير', 'titleEn': 'Reports', 'icon': Icons.bar_chart, 'color': Colors.amber, 'page': const ReportsScreen()},
    {'id': 'matches', 'title': 'المباريات', 'titleEn': 'Matches', 'icon': Icons.sports_soccer, 'color': Colors.cyan, 'page': const MatchesScreen()},
    {'id': 'audit', 'title': 'سجل التعديلات', 'titleEn': 'Audit Log', 'icon': Icons.history, 'color': Colors.blueGrey, 'page': const AuditLogScreen()},
    {'id': 'settings', 'title': 'الإعدادات', 'titleEn': 'Settings', 'icon': Icons.settings, 'color': Colors.grey, 'page': const SettingsScreen()},
  ];

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final sp = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _favorites = sp.getStringList('fav_services') ?? ['sales', 'network', 'wallets'];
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
    return ValueListenableBuilder<bool>(
      valueListenable: ThemeService.isDark,
      builder: (context, isDark, _) {
        return Scaffold(
          backgroundColor: ThemeService.bg(context),
          appBar: AppBar(
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset('assets/images/logo.png', height: 30),
                const SizedBox(width: 8),
                Text(LanguageService.tr('كل الخدمات', 'All Services'), style: TextStyle(color: ThemeService.text(context))),
              ],
            ),
          ),
          body: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.85,
            ),
            itemCount: _allServices.length,
            itemBuilder: (context, index) {
              final service = _allServices[index];
              final isFav = _favorites.contains(service['id']);

              return GestureDetector(
                onTap: () {
                  Navigator.push(context, SmoothPageRoute(page: service['page'])).then((_) => _loadFavorites());
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: ThemeService.card(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: ThemeService.border(context)),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircleAvatar(
                              backgroundColor: service['color'].withOpacity(0.1),
                              radius: 24,
                              child: Icon(service['icon'], color: service['color'], size: 28),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              LanguageService.tr(service['title'], service['titleEn'] ?? service['title']),
                              textAlign: TextAlign.center,
                              style: TextStyle(fontWeight: FontWeight.bold, color: ThemeService.text(context), fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 0, right: 0,
                        child: IconButton(
                          icon: Icon(isFav ? Icons.star : Icons.star_border, color: isFav ? Colors.amber : Colors.grey, size: 24),
                          onPressed: () => _toggleFavorite(service['id']),
                        ),
                      )
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
