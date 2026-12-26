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
import '../customers/customers_screen.dart';
import '../inventory/inventory_screen.dart';
import '../matches/matches_screen.dart';
import '../network/network_screen.dart';
import '../notifications/notifications_screen.dart';
import '../reports/reports_screen.dart';
import '../sales/sales_screen.dart';
import '../settings/settings_screen.dart';
import '../wallets/wallets_screen.dart';
import '../machines/machines_screen.dart';
import '../expenses/expenses_screen.dart';
import '../audit/audit_log_screen.dart';
import 'dashboard_assets_sheet.dart';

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

  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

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
    {'id': 'matches', 'title': 'المباريات', 'titleEn': 'Matches', 'icon': Icons.sports_soccer, 'color': Color(0xFF0891B2), 'screen': const MatchesScreen()},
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
    _searchCtrl.dispose();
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

  void _clearSearch() {
    _searchCtrl.clear();
    setState(() => _searchQuery = '');
    FocusScope.of(context).unfocus();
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
            final favoriteServices = _allServicesData
                .where((s) => _favorites.contains(s['id']) && !_quickIds.contains(s['id']))
                .toList();
            final size = MediaQuery.of(context).size;
            final isHide = _hide || privacyHide;
            final isSearching = _searchQuery.trim().isNotEmpty;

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
                              decoration: BoxDecoration(color: AppColors.primaryLight.withOpacity(0.30), borderRadius: BorderRadius.circular(120)),
                            ),
                          ),
                          Positioned(
                            left: -60 + math.cos(t * 0.8) * 18,
                            top: size.height * 0.55 + math.sin(t * 0.6) * 16,
                            child: Container(
                              width: size.width + 120, height: 180,
                              decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.15), borderRadius: BorderRadius.circular(110)),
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
                            // ===== Header =====
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(color: AppColors.primary, width: 1.5),
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(50),
                                          child: Image.asset('assets/images/logo.png', height: 36, width: 36, fit: BoxFit.cover),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        'Fazlaka',
                                        style: TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.w800,
                                          color: ThemeService.text(context),
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      _headerIcon(
                                        icon: Icons.logout,
                                        color: ThemeService.text(context),
                                        onTap: () async {
                                          await DbService.setAppLocked(true);
                                          if (context.mounted) {
                                            Navigator.pushAndRemoveUntil(context, SmoothPageRoute(page: const LockScreen()), (route) => false);
                                          }
                                        },
                                      ),
                                      const SizedBox(width: 6),
                                      _headerIcon(
                                        icon: _hide ? Icons.visibility_off : Icons.visibility,
                                        color: ThemeService.text(context),
                                        onTap: () => setState(() => _hide = !_hide),
                                      ),
                                      const SizedBox(width: 6),
                                      Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          _headerIcon(
                                            icon: Icons.notifications_none_rounded,
                                            color: ThemeService.text(context),
                                            onTap: () async {
                                              await Navigator.push(context, SmoothPageRoute(page: const NotificationsScreen()));
                                              loadData();
                                            },
                                          ),
                                          if (_alertsCount > 0)
                                            Positioned(
                                              right: -2, top: -2,
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                                decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(10)),
                                                child: Text('$_alertsCount', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            // ===== Search bar =====
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: ThemeService.cardMint(context),
                                  borderRadius: BorderRadius.circular(18),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary.withOpacity(isDark ? 0.15 : 0.10),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: TextField(
                                  controller: _searchCtrl,
                                  onChanged: (v) => setState(() => _searchQuery = v),
                                  style: TextStyle(color: ThemeService.text(context)),
                                  decoration: InputDecoration(
                                    hintText: LanguageService.tr('ابحث عن منتج / عميل / محفظة...', 'Search product / customer / wallet...'),
                                    hintStyle: TextStyle(color: ThemeService.textLight(context)),
                                    prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                                    suffixIcon: isSearching
                                        ? IconButton(
                                            icon: Icon(Icons.close, color: ThemeService.text(context)),
                                            onPressed: _clearSearch,
                                          )
                                        : null,
                                    filled: false,
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // ===== Search results or main content =====
                            if (isSearching)
                              _buildSearchResults(context, isHide)
                            else ...[
                              // ===== Hero Assets Card =====
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: GestureDetector(
                                  onTap: () => DashboardAssetsSheet.show(context, _hide),
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(24),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: isDark
                                            ? [const Color(0xFF0B6E68), const Color(0xFF084B47)]
                                            : [const Color(0xFF00C4B4), const Color(0xFF00948A)],
                                      ),
                                      borderRadius: BorderRadius.circular(24),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.primary.withOpacity(0.35),
                                          blurRadius: 22,
                                          offset: const Offset(0, 10),
                                        ),
                                        BoxShadow(
                                          color: AppColors.primary.withOpacity(0.10),
                                          blurRadius: 40,
                                          offset: const Offset(0, 16),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              LanguageService.tr('إجمالي الأصول', 'Total Assets'),
                                              style: const TextStyle(color: Colors.white70, fontSize: 15, letterSpacing: 0.3),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.all(6),
                                              decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), borderRadius: BorderRadius.circular(10)),
                                              child: const Icon(Icons.account_balance_rounded, color: Colors.white, size: 18),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 14),
                                        // ===== Animated Counter =====
                                        TweenAnimationBuilder<double>(
                                          tween: Tween<double>(begin: 0, end: isHide ? 0 : _totalAssets),
                                          duration: const Duration(milliseconds: 700),
                                          curve: Curves.easeOutCubic,
                                          builder: (context, value, _) {
                                            return Text(
                                              isHide ? '****' : '${formatter.format(value)} ${LanguageService.tr('ج', 'EGP')}',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 40,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 0.5,
                                                shadows: [Shadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2))],
                                              ),
                                            );
                                          },
                                        ),
                                        const SizedBox(height: 6),
                                        Container(
                                          height: 2,
                                          width: 70,
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(colors: [AppColors.gold, AppColors.goldLight]),
                                            borderRadius: BorderRadius.circular(2),
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            const Text('Fazlaka Master', style: TextStyle(color: Colors.white70, fontSize: 12, letterSpacing: 0.3)),
                                            Row(
                                              children: [
                                                Text(
                                                  LanguageService.tr('التفاصيل', 'Details'),
                                                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                                                ),
                                                const SizedBox(width: 2),
                                                const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 11),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // ===== Today's summary (3 mini cards) =====
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: Row(
                                  children: [
                                    _miniStat(
                                      context,
                                      icon: Icons.trending_up_rounded,
                                      label: LanguageService.tr('مبيعات', 'Sales'),
                                      value: isHide ? '****' : formatter.format(_todaySales),
                                      color: AppColors.success,
                                    ),
                                    const SizedBox(width: 10),
                                    _miniStat(
                                      context,
                                      icon: Icons.trending_down_rounded,
                                      label: LanguageService.tr('مصروفات', 'Expenses'),
                                      value: isHide ? '****' : formatter.format(_todayExpenses),
                                      color: AppColors.error,
                                    ),
                                    const SizedBox(width: 10),
                                    _miniStat(
                                      context,
                                      icon: Icons.diamond_rounded,
                                      label: LanguageService.tr('صافي', 'Net'),
                                      value: isHide ? '****' : formatter.format(_todayProfit),
                                      color: _todayProfit >= 0 ? AppColors.success : AppColors.error,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),

                              // ===== Quick actions (circular) =====
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                                  children: [
                                    _quickAction(
                                      context,
                                      icon: Icons.wifi_rounded,
                                      label: LanguageService.tr('الشبكة', 'Network'),
                                      color: isDark ? const Color(0xFF11504B) : AppColors.petrolSoft,
                                      onTap: () async {
                                        await Navigator.push(context, SmoothPageRoute(page: const NetworkScreen()));
                                        loadData();
                                      },
                                    ),
                                    _quickAction(
                                      context,
                                      icon: Icons.account_balance_wallet_rounded,
                                      label: LanguageService.tr('المحافظ', 'Wallets'),
                                      color: AppColors.primary,
                                      onTap: () async {
                                        await Navigator.push(context, SmoothPageRoute(page: const WalletsScreen()));
                                        loadData();
                                      },
                                    ),
                                    _quickAction(
                                      context,
                                      icon: Icons.storefront_rounded,
                                      label: LanguageService.tr('المبيعات', 'Sales'),
                                      color: isDark ? const Color(0xFF0B3D3A) : AppColors.textDark,
                                      onTap: () async {
                                        await Navigator.push(context, SmoothPageRoute(page: const SalesScreen()));
                                        loadData();
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 28),

                              // ===== Favorites =====
                              if (favoriteServices.isNotEmpty) ...[
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 4, height: 18,
                                        decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2)),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        LanguageService.tr('الفئات المفضلة', 'Favorite Services'),
                                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: ThemeService.text(context)),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  child: GridView.builder(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 3,
                                      crossAxisSpacing: 12,
                                      mainAxisSpacing: 12,
                                      childAspectRatio: 0.95,
                                    ),
                                    itemCount: favoriteServices.length,
                                    itemBuilder: (context, index) {
                                      final s = favoriteServices[index];
                                      return _favoriteCard(context, s, isDark);
                                    },
                                  ),
                                ),
                              ] else ...[
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: ThemeService.card(context),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: ThemeService.border(context)),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.star_border_rounded, color: AppColors.gold, size: 28),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            LanguageService.tr('أضف خدماتك المفضلة من شاشة الخدمات', 'Add your favorite services from Services'),
                                            style: TextStyle(fontSize: 13, color: ThemeService.textLight(context)),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 30),
                            ],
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

  // ===== Header Icon =====
  Widget _headerIcon({required IconData icon, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(50),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: ThemeService.card(context),
          shape: BoxShape.circle,
          border: Border.all(color: ThemeService.border(context)),
        ),
        child: Icon(icon, color: color, size: 22),
      ),
    );
  }

  // ===== Mini Stat Card (مع لمسة لونية خفيفة) =====
  Widget _miniStat(BuildContext context, {required IconData icon, required String label, required String value, required Color color}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withOpacity(0.06),
              ThemeService.card(context),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.15)),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 3)),
            BoxShadow(color: color.withOpacity(0.08), blurRadius: 16, offset: const Offset(0, 6)),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(color: color.withOpacity(0.14), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 14),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(color: ThemeService.textLight(context), fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // ===== Quick Action (circular) =====
  Widget _quickAction(BuildContext context, {required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(50),
          child: Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [color.withOpacity(0.95), color],
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.35),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
                BoxShadow(
                  color: color.withOpacity(0.15),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 30),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(fontWeight: FontWeight.bold, color: ThemeService.text(context), fontSize: 13),
        ),
      ],
    );
  }

  // ===== Favorite Service Card =====
  Widget _favoriteCard(BuildContext context, Map<String, dynamic> s, bool isDark) {
    final color = s['color'] as Color;
    return InkWell(
      onTap: () async {
        await Navigator.push(context, SmoothPageRoute(page: s['screen']));
        loadData();
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: ThemeService.card(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.18)),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
            BoxShadow(color: color.withOpacity(0.06), blurRadius: 18, offset: const Offset(0, 8)),
          ],
        ),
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
              child: Icon(s['icon'], color: color, size: 26),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                LanguageService.tr(s['title'] ?? '', s['titleEn'] ?? s['title'] ?? ''),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.bold, color: ThemeService.text(context), fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===== Search Results (inline) =====
  Widget _buildSearchResults(BuildContext context, bool isHide) {
    final q = _searchQuery.trim();
    final products = DbService.searchProducts(q);
    final customers = DbService.searchCustomers(q);
    final wallets = DbService.searchWallets(q);
    final fmt = NumberFormat.currency(symbol: LanguageService.tr('ج', 'EGP'), decimalDigits: 0, locale: 'en_US');

    if (products.isEmpty && customers.isEmpty && wallets.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.search_off_rounded, size: 56, color: ThemeService.textLight(context)),
              const SizedBox(height: 12),
              Text(
                LanguageService.tr('لا يوجد نتائج', 'No results'),
                style: TextStyle(color: ThemeService.textLight(context), fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (products.isNotEmpty) ...[
            _sectionTitle(context, LanguageService.tr('منتجات', 'Products')),
            ...products.map((p) => _resultTile(
                  context,
                  icon: Icons.inventory_2_rounded,
                  title: p.name,
                  subtitle: '${LanguageService.tr('سعر:', 'Price:')} ${isHide ? '****' : fmt.format(p.sellPrice)}  •  ${LanguageService.tr('متاح:', 'Available:')} ${p.trackSerial ? p.serials.length : p.qty}',
                  onTap: () {
                    _clearSearch();
                    Navigator.push(context, SmoothPageRoute(page: const InventoryScreen()));
                  },
                )),
          ],
          if (customers.isNotEmpty) ...[
            _sectionTitle(context, LanguageService.tr('عملاء', 'Customers')),
            ...customers.map((cu) => _resultTile(
                  context,
                  icon: Icons.person_rounded,
                  title: cu.name,
                  subtitle: '${LanguageService.tr('عليه:', 'Owes:')} ${isHide ? '****' : fmt.format(cu.remaining)}',
                  onTap: () {
                    _clearSearch();
                    Navigator.push(context, SmoothPageRoute(page: const CustomersScreen()));
                  },
                )),
          ],
          if (wallets.isNotEmpty) ...[
            _sectionTitle(context, LanguageService.tr('محافظ', 'Wallets')),
            ...wallets.map((w) => _resultTile(
                  context,
                  icon: Icons.account_balance_wallet_rounded,
                  title: w.name,
                  subtitle: '${LanguageService.tr('رصيد:', 'Balance:')} ${isHide ? '****' : fmt.format(w.balance)}',
                  onTap: () {
                    _clearSearch();
                    Navigator.push(context, SmoothPageRoute(page: const WalletsScreen()));
                  },
                )),
          ],
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Text(
        title,
        style: TextStyle(fontWeight: FontWeight.bold, color: ThemeService.text(context), fontSize: 14, letterSpacing: 0.3),
      ),
    );
  }

  Widget _resultTile(BuildContext context, {required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: ThemeService.card(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ThemeService.border(context)),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.12), shape: BoxShape.circle),
          child: Icon(icon, color: AppColors.primary, size: 22),
        ),
        title: Text(title, style: TextStyle(color: ThemeService.text(context), fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(subtitle, style: TextStyle(color: ThemeService.textLight(context), fontSize: 12)),
        onTap: onTap,
      ),
    );
  }
}
