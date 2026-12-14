import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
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

  late final AnimationController _bgCtrl;

  // ألوان نعناعي وتركواز حلو - مش فاقع
  static const _mintBg = Color(0xFFE6F7F3);
  static const _mintLight = Color(0xFFCFF2EB);
  static const _turquoise = Color(0xFF2EC4B6);
  static const _turquoiseSoft = Color(0xFF7EDDD2);
  static const _petrol = Color(0xFF0F3D3E);
  static const _petrolCard = Color(0xFF146666);
  static const _petrolDark = Color(0xFF0A2E2F);

  final List<Map<String, dynamic>> _allServicesData = [
    {'id': 'sales', 'title': 'المبيعات', 'icon': Icons.storefront, 'color': Color(0xFF0F766E), 'screen': const SalesScreen()},
    {'id': 'wallets', 'title': 'المحافظ', 'icon': Icons.account_balance_wallet, 'color': Color(0xFF0E7490), 'screen': const WalletsScreen()},
    {'id': 'network', 'title': 'الشبكة', 'icon': Icons.wifi, 'color': Color(0xFF0891B2), 'screen': const NetworkScreen()},
    {'id': 'machines', 'title': 'المكن', 'icon': Icons.point_of_sale, 'color': Color(0xFF0D9488), 'screen': const MachinesScreen()},
    {'id': 'customers', 'title': 'العملاء', 'icon': Icons.people, 'color': Color(0xFF155E75), 'screen': const CustomersScreen()},
    {'id': 'inventory', 'title': 'المخزون', 'icon': Icons.inventory_2, 'color': Color(0xFF0F766E), 'screen': const InventoryScreen()},
    {'id': 'expenses', 'title': 'المصروفات', 'icon': Icons.money_off, 'color': Color(0xFFBE123C), 'screen': const ExpensesScreen()},
    {'id': 'reports', 'title': 'التقارير', 'icon': Icons.bar_chart, 'color': Color(0xFF0D9488), 'screen': const ReportsScreen()},
    {'id': 'audit', 'title': 'سجل التعديلات', 'icon': Icons.history, 'color': Color(0xFF475569), 'screen': const AuditLogScreen()},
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
    });
  }

  void _showAssetsBreakdown() {
    final breakdown = DbService.getAssetsBreakdown();
    final fmt = NumberFormat('#,##0', 'en_US');
    showModalBottomSheet(
      context: context,
      backgroundColor: _mintBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('تفاصيل الأصول', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _petrol)),
            const SizedBox(height: 16),
            ...breakdown.entries.map((e) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(e.key, style: const TextStyle(fontSize: 16, color: _petrol)),
                  Text('${fmt.format(e.value)} EGP', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _petrol)),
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
    final formatter = NumberFormat('#,##0', 'en_US');
    final favoriteServices = _allServicesData.where((s) => _favorites.contains(s['id'])).toList();
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: _mintBg,
      body: Stack(
        children: [
          // الخلفية النعناعي
          Container(color: _mintBg),
          // خلفية متحركة هادية - موجات نعناعي وفقاعات تركواز
          AnimatedBuilder(
            animation: _bgCtrl,
            builder: (context, _) {
              final t = _bgCtrl.value * 2 * math.pi;
              return Stack(
                children: [
                  // موجة كبيرة هادية فوق
                  Positioned(
                    left: -80 + math.sin(t) * 20,
                    top: -60 + math.cos(t * 0.7) * 12,
                    child: Container(
                      width: size.width + 160, height: 220,
                      decoration: BoxDecoration(color: _turquoiseSoft.withOpacity(0.35), borderRadius: BorderRadius.circular(120)),
                    ),
                  ),
                  // موجة تانية تحت
                  Positioned(
                    left: -60 + math.cos(t * 0.8) * 18,
                    top: size.height * 0.55 + math.sin(t * 0.6) * 16,
                    child: Container(
                      width: size.width + 120, height: 180,
                      decoration: BoxDecoration(color: _turquoise.withOpacity(0.18), borderRadius: BorderRadius.circular(110)),
                    ),
                  ),
                  // فقاعات نعناعي بتتحرك بالراحة
                  ...[
                    {'l': 0.12, 't': 0.18, 's': 26.0, 'sp': 1.0},
                    {'l': 0.82, 't': 0.30, 's': 18.0, 'sp': 1.4},
                    {'l': 0.68, 't': 0.62, 's': 32.0, 'sp': 0.8},
                    {'l': 0.18, 't': 0.72, 's': 20.0, 'sp': 1.2},
                    {'l': 0.88, 't': 0.78, 's': 14.0, 'sp': 1.6},
                  ].map((b) {
                    final tt = _bgCtrl.value * 2 * math.pi * (b['sp'] as double);
                    return Positioned(
                      left: size.width * (b['l'] as double) + math.cos(tt) * 12,
                      top: size.height * (b['t'] as double) + math.sin(tt) * 18,
                      child: Container(
                        width: b['s'] as double, height: b['s'] as double,
                        decoration: BoxDecoration(color: _turquoise.withOpacity(0.22), shape: BoxShape.circle),
                      ),
                    );
                  }).toList(),
                ],
              );
            },
          ),
          SafeArea(
            child: RefreshIndicator(
              color: _turquoise,
              onRefresh: () async => loadData(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _turquoise, width: 1.5)),
                                child: ClipRRect(borderRadius: BorderRadius.circular(50), child: Image.asset('assets/images/logo.png', height: 35, width: 35, fit: BoxFit.cover)),
                              ),
                              const SizedBox(width: 12),
                              const Text('Fazlaka', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _petrol)),
                            ],
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.logout, color: _petrol),
                                onPressed: () async {
                                  await DbService.setAppLocked(true);
                                  if (context.mounted) {
                                    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LockScreen()), (route) => false);
                                  }
                                },
                              ),
                              IconButton(icon: Icon(_hide ? Icons.visibility_off : Icons.visibility, color: _petrol), onPressed: () => setState(() => _hide = !_hide)),
                              Stack(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.notifications, color: _petrol, size: 28),
                                    onPressed: () async {
                                      await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()));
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
                    GestureDetector(
                      onTap: _showAssetsBreakdown,
                      child: Container(
                        margin: const EdgeInsets.all(16),
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: _turquoise,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [BoxShadow(color: _turquoise.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('إجمالي الأصول', style: TextStyle(color: Colors.white70, fontSize: 16)),
                            const SizedBox(height: 8),
                            Text(_hide ? '****' : '${formatter.format(_totalAssets)} EGP', style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            const Text('Fazlaka Master', style: TextStyle(color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        style: const TextStyle(color: _petrol),
                        decoration: InputDecoration(
                          hintText: 'ابحث عن منتج / عميل / محفظة...', hintStyle: const TextStyle(color: _petrolDark),
                          prefixIcon: const Icon(Icons.search, color: _turquoise), filled: true, fillColor: _mintLight,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          _buildBigBtn('الشبكة', Icons.wifi, _petrolCard, () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const NetworkScreen())); loadData(); }),
                          const SizedBox(width: 12),
                          _buildBigBtn('المحافظ', Icons.account_balance_wallet, _turquoise, () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletsScreen())); loadData(); }),
                          const SizedBox(width: 12),
                          _buildBigBtn('المبيعات', Icons.storefront, _petrol, () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const SalesScreen())); loadData(); }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Align(alignment: Alignment.centerRight, child: Text('الفئات المفضلة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _petrol)))),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: GridView.builder(
                        shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 0.85),
                        itemCount: favoriteServices.length,
                        itemBuilder: (context, index) {
                          final s = favoriteServices[index];
                          return InkWell(
                            onTap: () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => s['screen'])); loadData(); },
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              decoration: BoxDecoration(color: _mintLight, borderRadius: BorderRadius.circular(16), border: Border.all(color: _turquoise.withOpacity(0.3))),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CircleAvatar(backgroundColor: (s['color'] as Color).withOpacity(0.15), child: Icon(s['icon'], color: s['color'])),
                                  const SizedBox(height: 8),
                                  Text(s['title'], style: const TextStyle(fontWeight: FontWeight.bold, color: _petrol, fontSize: 12)),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBigBtn(String title, IconData icon, Color color, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap, borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 90, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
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
