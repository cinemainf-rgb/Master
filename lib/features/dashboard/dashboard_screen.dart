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
    {
      'id': 'sales',
      'title': 'المبيعات',
      'titleEn': 'Sales',
      'icon': Icons.storefront_rounded,
      'color': Color(0xFF14C8B8),
      'screen': const SalesScreen()
    },
    {
      'id': 'wallets',
      'title': 'المحافظ',
      'titleEn': 'Wallets',
      'icon': Icons.account_balance_wallet_rounded,
      'color': Color(0xFF3B82F6),
      'screen': const WalletsScreen()
    },
    {
      'id': 'network',
      'title': 'الشبكة',
      'titleEn': 'Network',
      'icon': Icons.wifi_rounded,
      'color': Color(0xFF0891B2),
      'screen': const NetworkScreen()
    },
    {
      'id': 'machines',
      'title': 'المكن',
      'titleEn': 'Machines',
      'icon': Icons.point_of_sale_rounded,
      'color': Color(0xFFF59E0B),
      'screen': const MachinesScreen()
    },
    {
      'id': 'customers',
      'title': 'العملاء',
      'titleEn': 'Customers',
      'icon': Icons.people_rounded,
      'color': Color(0xFF6366F1),
      'screen': const CustomersScreen()
    },
    {
      'id': 'inventory',
      'title': 'المخزون',
      'titleEn': 'Inventory',
      'icon': Icons.inventory_2_rounded,
      'color': Color(0xFF8B5CF6),
      'screen': const InventoryScreen()
    },
    {
      'id': 'expenses',
      'title': 'المصروفات',
      'titleEn': 'Expenses',
      'icon': Icons.money_off_rounded,
      'color': Color(0xFFEF4444),
      'screen': const ExpensesScreen()
    },
    {
      'id': 'reports',
      'title': 'التقارير',
      'titleEn': 'Reports',
      'icon': Icons.bar_chart_rounded,
      'color': Color(0xFF10B981),
      'screen': const ReportsScreen()
    },
    {
      'id': 'matches',
      'title': 'المباريات',
      'titleEn': 'Matches',
      'icon': Icons.sports_soccer_rounded,
      'color': Color(0xFF06B6D4),
      'screen': const MatchesScreen()
    },
    {
      'id': 'audit',
      'title': 'سجل التعديلات',
      'titleEn': 'Audit Log',
      'icon': Icons.history_rounded,
      'color': Color(0xFF64748B),
      'screen': const AuditLogScreen()
    },
    {
      'id': 'settings',
      'title': 'الإعدادات',
      'titleEn': 'Settings',
      'icon': Icons.settings_rounded,
      'color': Color(0xFF94A3B8),
      'screen': const SettingsScreen()
    },
  ];

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    )..repeat();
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
      _favorites =
          sp.getStringList('fav_services') ?? ['sales', 'network', 'wallets'];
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
                .where((s) =>
                    _favorites.contains(s['id']) &&
                    !_quickIds.contains(s['id']))
                .toList();
            final size = MediaQuery.of(context).size;
            final isHide = _hide || privacyHide;
            final isSearching = _searchQuery.trim().isNotEmpty;

            return Scaffold(
              backgroundColor: ThemeService.bg(context),
              body: Stack(
                children: [
                  Container(color: ThemeService.bg(context)),
                  _buildAnimatedBackground(size),
                  SafeArea(
                    child: RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: () async => loadData(),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: Column(
                          children: [
                            _buildHeader(context, isHide, formatter),
                            const SizedBox(height: 12),
                            _buildSearchBar(context, isSearching, formatter, isHide),
                            const SizedBox(height: 16),
                            if (isSearching)
                              _buildSearchResults(context, isHide, formatter)
                            else ...[
                              _buildHeroCard(context, isHide, formatter),
                              const SizedBox(height: 16),
                              _buildMiniStats(context, isHide, formatter),
                              const SizedBox(height: 20),
                              _buildQuickActions(context),
                              const SizedBox(height: 28),
                              if (favoriteServices.isNotEmpty) ...[
                                _buildSectionTitle(
                                  context,
                                  LanguageService.tr(
                                      'الفئات المفضلة', 'Favorite Services'),
                                ),
                                const SizedBox(height: 14),
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 16),
                                  child: GridView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 3,
                                      crossAxisSpacing: 12,
                                      mainAxisSpacing: 12,
                                      childAspectRatio: 0.92,
                                    ),
                                    itemCount: favoriteServices.length,
                                    itemBuilder: (context, index) {
                                      return _buildFavoriteCard(
                                          context, favoriteServices[index]);
                                    },
                                  ),
                                ),
                              ] else ...[
                                _buildEmptyFavorites(context),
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

  Widget _buildAnimatedBackground(Size size) {
    return AnimatedBuilder(
      animation: _bgCtrl,
      builder: (context, _) {
        final t = _bgCtrl.value * 2 * math.pi;
        return Stack(
          children: [
            Positioned(
              left: -80 + math.sin(t) * 20,
              top: -60 + math.cos(t * 0.7) * 15,
              child: Container(
                width: size.width * 0.9,
                height: 240,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(140),
                ),
              ),
            ),
            Positioned(
              right: -80 + math.cos(t * 0.8) * 20,
              bottom: 100 + math.sin(t * 0.6) * 20,
              child: Container(
                width: size.width * 0.7,
                height: 200,
                decoration: BoxDecoration(
                  color: AppColors.gold.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(120),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, bool isHide, NumberFormat formatter) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [AppColors.goldLight, AppColors.gold],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.gold.withOpacity(0.4),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: ThemeService.surface(context),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(50),
                    child: Image.asset(
                      'assets/images/logo.png',
                      height: 34,
                      width: 34,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.storefront_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [AppColors.goldLight, AppColors.gold],
                    ).createShader(bounds),
                    child: const Text(
                      'Fazlaka',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  Text(
                    LanguageService.tr('لوحة التحكم', 'Dashboard'),
                    style: TextStyle(
                      fontSize: 10.5,
                      color: ThemeService.textMuted(context),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Row(
            children: [
              _headerIcon(
                context,
                icon: Icons.logout_rounded,
                color: ThemeService.text(context),
                onTap: () async {
                  await DbService.setAppLocked(true);
                  if (context.mounted) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      SmoothPageRoute(page: const LockScreen()),
                      (route) => false,
                    );
                  }
                },
              ),
              const SizedBox(width: 6),
              _headerIcon(
                context,
                icon: _hide
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                color: ThemeService.text(context),
                onTap: () => setState(() => _hide = !_hide),
              ),
              const SizedBox(width: 6),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  _headerIcon(
                    context,
                    icon: Icons.notifications_rounded,
                    color: ThemeService.text(context),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        SmoothPageRoute(page: const NotificationsScreen()),
                      );
                      loadData();
                    },
                  ),
                  if (_alertsCount > 0)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.error.withOpacity(0.5),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: Text(
                          '$_alertsCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerIcon(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(50),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: ThemeService.surface(context),
          shape: BoxShape.circle,
          border: Border.all(color: ThemeService.border(context)),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context, bool isSearching,
      NumberFormat formatter, bool isHide) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          color: ThemeService.surface(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: ThemeService.border(context)),
        ),
        child: TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _searchQuery = v),
          style: TextStyle(
              color: ThemeService.text(context), fontSize: 14),
          decoration: InputDecoration(
            hintText: LanguageService.tr(
                'ابحث عن منتج / عميل / محفظة...',
                'Search product / customer / wallet...'),
            hintStyle: TextStyle(
              color: ThemeService.textMuted(context),
              fontSize: 13,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppColors.primary,
              size: 22,
            ),
            suffixIcon: isSearching
                ? IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      color: ThemeService.textMuted(context),
                      size: 20,
                    ),
                    onPressed: _clearSearch,
                  )
                : null,
            filled: false,
            border: InputBorder.none,
            contentPadding:
                const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroCard(
      BuildContext context, bool isHide, NumberFormat formatter) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        onTap: () => DashboardAssetsSheet.show(context, _hide),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF14C8B8), Color(0xFF0A8E82), Color(0xFF065E56)],
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.4),
                blurRadius: 24,
                offset: const Offset(0, 12),
                spreadRadius: 1,
              ),
              BoxShadow(
                color: AppColors.primary.withOpacity(0.15),
                blurRadius: 48,
                offset: const Offset(0, 20),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                right: -20,
                top: -20,
                child: Icon(
                  Icons.account_balance_rounded,
                  size: 130,
                  color: Colors.white.withOpacity(0.06),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        LanguageService.tr('إجمالي الأصول', 'Total Assets'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          letterSpacing: 0.3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.trending_up_rounded,
                              color: Colors.white,
                              size: 13,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              LanguageService.tr('مباشر', 'Live'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                        begin: 0, end: isHide ? 0 : _totalAssets),
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return Text(
                        isHide
                            ? '****'
                            : '${formatter.format(value)} ${LanguageService.tr('ج', 'EGP')}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                          height: 1.1,
                          shadows: [
                            Shadow(
                              color: Colors.black26,
                              blurRadius: 8,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 3,
                    width: 60,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          colors: [AppColors.goldLight, AppColors.gold]),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Fazlaka Master',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 11.5,
                          letterSpacing: 0.3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            LanguageService.tr('التفاصيل', 'Details'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: Colors.white,
                            size: 11,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiniStats(
      BuildContext context, bool isHide, NumberFormat formatter) {
    return Padding(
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
    );
  }

  Widget _miniStat(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: BoxDecoration(
          color: ThemeService.surface(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.25), width: 1),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: color.withOpacity(0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: color,
                fontSize: 13,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: ThemeService.textMuted(context),
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _quickAction(
            context,
            icon: Icons.wifi_rounded,
            label: LanguageService.tr('الشبكة', 'Network'),
            color: const Color(0xFF0891B2),
            onTap: () async {
              await Navigator.push(
                  context, SmoothPageRoute(page: const NetworkScreen()));
              loadData();
            },
          ),
          _quickAction(
            context,
            icon: Icons.account_balance_wallet_rounded,
            label: LanguageService.tr('المحافظ', 'Wallets'),
            color: AppColors.primary,
            onTap: () async {
              await Navigator.push(
                  context, SmoothPageRoute(page: const WalletsScreen()));
              loadData();
            },
          ),
          _quickAction(
            context,
            icon: Icons.storefront_rounded,
            label: LanguageService.tr('المبيعات', 'Sales'),
            color: const Color(0xFF8B5CF6),
            onTap: () async {
              await Navigator.push(
                  context, SmoothPageRoute(page: const SalesScreen()));
              loadData();
            },
          ),
        ],
      ),
    );
  }

  Widget _quickAction(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(50),
          child: Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [color, color.withOpacity(0.75)],
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.45),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: ThemeService.text(context),
            fontSize: 12.5,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: ThemeService.text(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFavoriteCard(BuildContext context, Map<String, dynamic> s) {
    final color = s['color'] as Color;
    return InkWell(
      onTap: () async {
        await Navigator.push(context, SmoothPageRoute(page: s['screen']));
        loadData();
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          color: ThemeService.surface(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withOpacity(0.2), width: 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: color.withOpacity(0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(s['icon'], color: color, size: 24),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                LanguageService.tr(
                  s['title'] ?? '',
                  s['titleEn'] ?? s['title'] ?? '',
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: ThemeService.text(context),
                  fontSize: 11.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyFavorites(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: ThemeService.surface(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: ThemeService.border(context)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.gold.withOpacity(0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.star_border_rounded,
                color: AppColors.gold,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                LanguageService.tr(
                  'أضف خدماتك المفضلة من شاشة الخدمات',
                  'Add your favorite services from Services',
                ),
                style: TextStyle(
                  fontSize: 13,
                  color: ThemeService.textMuted(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResults(
      BuildContext context, bool isHide, NumberFormat formatter) {
    final q = _searchQuery.trim();
    final products = DbService.searchProducts(q);
    final customers = DbService.searchCustomers(q);
    final wallets = DbService.searchWallets(q);
    final fmt = NumberFormat.currency(
      symbol: LanguageService.tr('ج', 'EGP'),
      decimalDigits: 0,
      locale: 'en_US',
    );

    if (products.isEmpty && customers.isEmpty && wallets.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.search_off_rounded,
                size: 56,
                color: ThemeService.textMuted(context),
              ),
              const SizedBox(height: 12),
              Text(
                LanguageService.tr('لا يوجد نتائج', 'No results'),
                style: TextStyle(
                  color: ThemeService.textMuted(context),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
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
            _searchSectionTitle(
                context, LanguageService.tr('منتجات', 'Products')),
            ...products.map((p) => _searchTile(
                  context,
                  icon: Icons.inventory_2_rounded,
                  title: p.name,
                  subtitle:
                      '${LanguageService.tr('سعر:', 'Price:')} ${isHide ? '****' : fmt.format(p.sellPrice)}  •  ${LanguageService.tr('متاح:', 'Available:')} ${p.trackSerial ? p.serials.length : p.qty}',
                  onTap: () {
                    _clearSearch();
                    Navigator.push(
                        context,
                        SmoothPageRoute(page: const InventoryScreen()));
                  },
                )),
          ],
          if (customers.isNotEmpty) ...[
            _searchSectionTitle(
                context, LanguageService.tr('عملاء', 'Customers')),
            ...customers.map((cu) => _searchTile(
                  context,
                  icon: Icons.person_rounded,
                  title: cu.name,
                  subtitle:
                      '${LanguageService.tr('عليه:', 'Owes:')} ${isHide ? '****' : fmt.format(cu.remaining)}',
                  onTap: () {
                    _clearSearch();
                    Navigator.push(
                        context,
                        SmoothPageRoute(page: const CustomersScreen()));
                  },
                )),
          ],
          if (wallets.isNotEmpty) ...[
            _searchSectionTitle(
                context, LanguageService.tr('محافظ', 'Wallets')),
            ...wallets.map((w) => _searchTile(
                  context,
                  icon: Icons.account_balance_wallet_rounded,
                  title: w.name,
                  subtitle:
                      '${LanguageService.tr('رصيد:', 'Balance:')} ${isHide ? '****' : fmt.format(w.balance)}',
                  onTap: () {
                    _clearSearch();
                    Navigator.push(context,
                        SmoothPageRoute(page: const WalletsScreen()));
                  },
                )),
          ],
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _searchSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: ThemeService.text(context),
          fontSize: 13,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _searchTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: ThemeService.surface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ThemeService.border(context)),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: ThemeService.text(context),
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            color: ThemeService.textMuted(context),
            fontSize: 12,
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}
