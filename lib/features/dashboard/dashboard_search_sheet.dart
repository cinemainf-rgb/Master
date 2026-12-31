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
    {
      'id': 'sales',
      'title': 'المبيعات',
      'titleEn': 'Sales',
      'icon': Icons.storefront_rounded,
      'color': Color(0xFF14C8B8),
      'page': const SalesScreen()
    },
    {
      'id': 'wallets',
      'title': 'المحافظ',
      'titleEn': 'Wallets',
      'icon': Icons.account_balance_wallet_rounded,
      'color': Color(0xFF3B82F6),
      'page': const WalletsScreen()
    },
    {
      'id': 'network',
      'title': 'الشبكة',
      'titleEn': 'Network',
      'icon': Icons.wifi_rounded,
      'color': Color(0xFF0891B2),
      'page': const NetworkScreen()
    },
    {
      'id': 'machines',
      'title': 'المكن',
      'titleEn': 'Machines',
      'icon': Icons.point_of_sale_rounded,
      'color': Color(0xFFF59E0B),
      'page': const MachinesScreen()
    },
    {
      'id': 'customers',
      'title': 'العملاء',
      'titleEn': 'Customers',
      'icon': Icons.people_rounded,
      'color': Color(0xFF6366F1),
      'page': const CustomersScreen()
    },
    {
      'id': 'inventory',
      'title': 'المخزون',
      'titleEn': 'Inventory',
      'icon': Icons.inventory_2_rounded,
      'color': Color(0xFF8B5CF6),
      'page': const InventoryScreen()
    },
    {
      'id': 'expenses',
      'title': 'المصروفات',
      'titleEn': 'Expenses',
      'icon': Icons.money_off_rounded,
      'color': Color(0xFFEF4444),
      'page': const ExpensesScreen()
    },
    {
      'id': 'reports',
      'title': 'التقارير',
      'titleEn': 'Reports',
      'icon': Icons.bar_chart_rounded,
      'color': Color(0xFF10B981),
      'page': const ReportsScreen()
    },
    {
      'id': 'matches',
      'title': 'المباريات',
      'titleEn': 'Matches',
      'icon': Icons.sports_soccer_rounded,
      'color': Color(0xFF06B6D4),
      'page': const MatchesScreen()
    },
    {
      'id': 'audit',
      'title': 'سجل التعديلات',
      'titleEn': 'Audit Log',
      'icon': Icons.history_rounded,
      'color': Color(0xFF64748B),
      'page': const AuditLogScreen()
    },
    {
      'id': 'settings',
      'title': 'الإعدادات',
      'titleEn': 'Settings',
      'icon': Icons.settings_rounded,
      'color': Color(0xFF94A3B8),
      'page': const SettingsScreen()
    },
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
      _favorites =
          sp.getStringList('fav_services') ?? ['sales', 'network', 'wallets'];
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
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.grid_view_rounded,
                      color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 10),
                Text(
                  LanguageService.tr('كل الخدمات', 'All Services'),
                  style: TextStyle(
                    color: ThemeService.text(context),
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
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
              final color = service['color'] as Color;

              return GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    SmoothPageRoute(page: service['page']),
                  ).then((_) => _loadFavorites());
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: ThemeService.surface(context),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: ThemeService.border(context)),
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: color.withOpacity(0.14),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(service['icon'],
                                  color: color, size: 26),
                            ),
                            const SizedBox(height: 10),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: Text(
                                LanguageService.tr(
                                  service['title'],
                                  service['titleEn'] ?? service['title'],
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: ThemeService.text(context),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 2,
                        right: 2,
                        child: IconButton(
                          icon: Icon(
                            isFav ? Icons.star_rounded : Icons.star_border_rounded,
                            color: isFav ? AppColors.gold : ThemeService.textMuted(context),
                            size: 22,
                          ),
                          onPressed: () => _toggleFavorite(service['id']),
                        ),
                      ),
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
