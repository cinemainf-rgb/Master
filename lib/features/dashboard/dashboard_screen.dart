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
import '../settings/settings_screen.dart';
import 'dashboard_assets_sheet.dart';
import 'dashboard_search_sheet.dart';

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

  // الأزرار الكبيرة الثابتة — تُستثنى من شبكة المفضلة عشان منع التكرار
  static const _quickIds = ['network', 'wallets', 'sales'];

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
    {'id': 'settings', 'title': 'الإعدادات', 'titleEn': 'Settings', 'icon': Icons.settings, 'color': Color(0xFF6B7280), 'screen': const SettingsScreen()},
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

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ThemeService.isDark,
      builder: (context, isDark, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: PrivacyService.hide,
          builder: (context, privacyHide, __) {
            final formatter = NumberFormat('#,##0', 'en_US');
            // نستثني الأزرار الثابتة من شبكة المفضلة لمنع التكرار
            final favoriteServices = _allServicesData
                .where((s) => _favorites.contains(s['id']) && !_quickIds.contains(s['id']))
                .toList();
            final size = MediaQuery.of(context).size;
            final isHide = _hide || privacyHide;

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
                            // Header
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
                                      Text('Fazlaka', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: ThemeService.text(context))),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      IconButton(
                                        icon: Icon(Icons.logout, color: ThemeService.text(context)),
                                        onPressed: () async {
                                          await DbService.setAppLocked(true);
                                          if (context.mounted) {
                                            Navigator.pushAndRemoveUntil(context, SmoothPageRoute(page: const LockScreen()), (route) => false);
                                          }
                                        },
                                      ),
                                      IconButton(
                                        icon: Icon(_hide ? Icons.visibility_off : Icons.visibility, color: ThemeService.text(context)),
                                        onPressed: () => setState(() => _hide = !_hide),
                                      ),
                                      Stack(
                                        children: [
                                          IconButton(
                                            icon: Icon(Icons.notifications, color: ThemeService.text(context), size: 28),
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
                            // إجمالي الأصول
                            GestureDetector(
                              onTap: () => DashboardAssetsSheet.show(context, _hide),
                              child: Container(
                                margin: const EdgeInsets.all(16),
                                width: double.infinity,
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF0B5E58) : AppColors.primary,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(LanguageService.tr('إجمالي الأصول', 'Total Assets'), style: const TextStyle(color: Colors.white70, fontSize: 16)),
                                    const SizedBox(height: 8),
                                    Text(isHide ? '****' : '${formatter.format(_totalAssets)} ${LanguageService.tr('ج', 'EGP')}', style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 8),
                                    const Text('Fazlaka Master', style: TextStyle(color: Colors.white70, fontSize: 12)),
                                  ],
                                ),
                              ),
                            ),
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
                            // شريط البحث
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: GestureDetector(
                                onTap: () => DashboardSearchSheet.show(context),
                                child: AbsorbPointer(
                                  child: TextField(
                                    style: TextStyle(color: ThemeService.text(context)),
                                    decoration: InputDecoration(
                                      hintText: LanguageService.tr('ابحث عن منتج / عميل / محفظة...', 'Search product / customer / wallet...'),
                                      hintStyle: const TextStyle(color: AppColors.textLight),
                                      prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                                      filled: true,
                                      fillColor: ThemeService.cardMint(context),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            // الأزرار الكبيرة (سريعة)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Row(
                                children: [
                                  _buildBigBtn(LanguageService.tr('الشبكة', 'Network'), Icons.wifi, isDark ? const Color(0xFF11504B) : AppColors.petrolSoft, () async { await Navigator.push(context, SmoothPageRoute(page: const NetworkScreen())); loadData(); }),
                                  const SizedBox(width: 12),
                                  _buildBigBtn(LanguageService.tr('المحافظ', 'Wallets'), Icons.account_balance_wallet, AppColors.primary, () async { await Navigator.push(context, SmoothPageRoute(page: const WalletsScreen())); loadData(); }),
                                  const SizedBox(width: 12),
                                  _buildBigBtn(LanguageService.tr('المبيعات', 'Sales'), Icons.storefront, isDark ? const Color(0xFF0B3D3A) : AppColors.textDark, () async { await Navigator.push(context, SmoothPageRoute(page: const SalesScreen())); loadData(); }),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                            // المفضلة (بدون تكرار)
                            if (favoriteServices.isNotEmpty) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: Text(LanguageService.tr('الفئات المفضلة', 'Favorite Services'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: ThemeService.text(context))),
                                ),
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
                                        await Navigator.push(context, SmoothPageRoute(page: s['screen']));
                                        loadData();
                                      },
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
                            ] else ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: Text(LanguageService.tr('أضف خدمات للمفضلة من شاشة الخدمات', 'Add services to favorites from Services'), style: TextStyle(fontSize: 13, color: ThemeService.textLight(context))),
                                ),
                              ),
                            ],
                            const SizedBox(height: 40),
                          ],
                        ),
                      ),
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
