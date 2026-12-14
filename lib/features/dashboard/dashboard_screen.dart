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

  // ورق مصري متحرك - جوه الشاشة مش بره
  final List<_Banknote> _notes = [
    _Banknote(left: 0.02, top: 0.06, w: 150, rot: -0.35, speed: 1.0, value: '200', color: Color(0xFF1B7A4D), light: Color(0xFF2E9E66), label: 'مائتا جنيه'),
    _Banknote(left: 0.68, top: 0.04, w: 130, rot: 0.30, speed: 1.4, value: '100', color: Color(0xFF6A4C93), light: Color(0xFF8A6AB5), label: 'مائة جنيه'),
    _Banknote(left: 0.55, top: 0.28, w: 120, rot: -0.20, speed: 0.8, value: '50', color: Color(0xFFC47A1A), light: Color(0xFFE09A3A), label: 'خمسون جنيهاً'),
    _Banknote(left: 0.05, top: 0.38, w: 135, rot: 0.25, speed: 1.2, value: '100', color: Color(0xFF6A4C93), light: Color(0xFF8A6AB5), label: 'مائة جنيه'),
    _Banknote(left: 0.72, top: 0.52, w: 145, rot: -0.30, speed: 0.9, value: '200', color: Color(0xFF1B7A4D), light: Color(0xFF2E9E66), label: 'مائتا جنيه'),
    _Banknote(left: 0.08, top: 0.62, w: 115, rot: 0.18, speed: 1.5, value: '50', color: Color(0xFFC47A1A), light: Color(0xFFE09A3A), label: 'خمسون جنيهاً'),
    _Banknote(left: 0.45, top: 0.72, w: 140, rot: -0.15, speed: 1.1, value: '200', color: Color(0xFF1B7A4D), light: Color(0xFF2E9E66), label: 'مائتا جنيه'),
    _Banknote(left: 0.62, top: 0.85, w: 125, rot: 0.28, speed: 1.3, value: '100', color: Color(0xFF6A4C93), light: Color(0xFF8A6AB5), label: 'مائة جنيه'),
  ];

  final List<Map<String, dynamic>> _allServicesData = [
    {'id': 'sales', 'title': 'المبيعات', 'icon': Icons.storefront, 'color': Colors.green, 'screen': const SalesScreen()},
    {'id': 'wallets', 'title': 'المحافظ', 'icon': Icons.account_balance_wallet, 'color': Colors.purple, 'screen': const WalletsScreen()},
    {'id': 'network', 'title': 'الشبكة', 'icon': Icons.wifi, 'color': Colors.cyan, 'screen': const NetworkScreen()},
    {'id': 'machines', 'title': 'المكن', 'icon': Icons.point_of_sale, 'color': Colors.orange, 'screen': const MachinesScreen()},
    {'id': 'customers', 'title': 'العملاء', 'icon': Icons.people, 'color': Colors.blue, 'screen': const CustomersScreen()},
    {'id': 'inventory', 'title': 'المخزون', 'icon': Icons.inventory_2, 'color': Colors.teal, 'screen': const InventoryScreen()},
    {'id': 'expenses', 'title': 'المصروفات', 'icon': Icons.money_off, 'color': Colors.redAccent, 'screen': const ExpensesScreen()},
    {'id': 'reports', 'title': 'التقارير', 'icon': Icons.bar_chart, 'color': Colors.amber, 'screen': const ReportsScreen()},
    {'id': 'audit', 'title': 'سجل التعديلات', 'icon': Icons.history, 'color': Colors.blueGrey, 'screen': const AuditLogScreen()},
  ];

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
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
      backgroundColor: const Color(0xFF0E3B2E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('تفاصيل الأصول', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 16),
            ...breakdown.entries.map((e) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(e.key, style: const TextStyle(fontSize: 16, color: Colors.white70)),
                  Text('${fmt.format(e.value)} EGP', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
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
      backgroundColor: const Color(0xFF0A2E22),
      body: Stack(
        children: [
          // الخلفية البترولي الزمردي
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF0E4A38), Color(0xFF0A2E22), Color(0xFF071F17)],
              ),
            ),
          ),
          // العملات الورقية المصرية المتحركة - جوه الشاشة
          AnimatedBuilder(
            animation: _bgCtrl,
            builder: (context, _) {
              return Stack(
                children: _notes.map((n) {
                  final t = _bgCtrl.value * 2 * math.pi * n.speed;
                  final dy = math.sin(t) * 18;
                  final dx = math.cos(t * 0.7) * 10;
                  final rot = n.rot + math.sin(t) * 0.08;
                  return Positioned(
                    left: size.width * n.left + dx,
                    top: size.height * n.top + dy,
                    child: Transform.rotate(
                      angle: rot,
                      child: Opacity(
                        opacity: 0.55,
                        child: _EgyptianBanknote(note: n),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          // طبقة تعتيم خفيفة عشان الكلام يفضل واضح
          Container(color: Colors.black.withOpacity(0.15)),
          SafeArea(
            child: RefreshIndicator(
              color: AppColors.gold,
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
                                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.gold, width: 1.5)),
                                child: ClipRRect(borderRadius: BorderRadius.circular(50), child: Image.asset('assets/images/logo.png', height: 35, width: 35, fit: BoxFit.cover)),
                              ),
                              const SizedBox(width: 12),
                              const Text('Fazlaka', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                            ],
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.logout, color: Colors.white70),
                                onPressed: () async {
                                  await DbService.setAppLocked(true);
                                  if (context.mounted) {
                                    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LockScreen()), (route) => false);
                                  }
                                },
                              ),
                              IconButton(icon: Icon(_hide ? Icons.visibility_off : Icons.visibility, color: Colors.white), onPressed: () => setState(() => _hide = !_hide)),
                              Stack(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.notifications, color: Colors.white, size: 28),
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
                          color: Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.gold.withOpacity(0.5)),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 15, offset: const Offset(0, 8))],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('إجمالي الأصول', style: TextStyle(color: Colors.white70, fontSize: 16)),
                            const SizedBox(height: 8),
                            Text(_hide ? '****' : '${formatter.format(_totalAssets)} EGP', style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            const Text('Fazlaka Master', style: TextStyle(color: Colors.white38, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'ابحث عن منتج / عميل / محفظة...', hintStyle: const TextStyle(color: Colors.white54),
                          prefixIcon: const Icon(Icons.search, color: AppColors.gold), filled: true, fillColor: Colors.white.withOpacity(0.10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          _buildBigBtn('الشبكة', Icons.wifi, const Color(0xFF0891B2), () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const NetworkScreen())); loadData(); }),
                          const SizedBox(width: 12),
                          _buildBigBtn('المحافظ', Icons.account_balance_wallet, const Color(0xFF6D28D9), () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletsScreen())); loadData(); }),
                          const SizedBox(width: 12),
                          _buildBigBtn('المبيعات', Icons.storefront, const Color(0xFF15803D), () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const SalesScreen())); loadData(); }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Align(alignment: Alignment.centerRight, child: Text('الفئات المفضلة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)))),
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
                              decoration: BoxDecoration(color: Colors.white.withOpacity(0.10), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.15))),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CircleAvatar(backgroundColor: (s['color'] as Color).withOpacity(0.25), child: Icon(s['icon'], color: Colors.white)),
                                  const SizedBox(height: 8),
                                  Text(s['title'], style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 12)),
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
          height: 90, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 10, offset: const Offset(0, 5))]),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // عملة ذهبي جواها الرمز - مش الرمز لوحده
              Container(
                width: 42, height: 42,
                decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.gold, border: Border.all(color: Colors.white.withOpacity(0.7), width: 1.5)),
                child: Icon(icon, color: const Color(0xFF0A2E22), size: 22),
              ),
              const SizedBox(height: 6),
              Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Banknote {
  final double left;
  final double top;
  final double w;
  final double rot;
  final double speed;
  final String value;
  final Color color;
  final Color light;
  final String label;
  const _Banknote({required this.left, required this.top, required this.w, required this.rot, required this.speed, required this.value, required this.color, required this.light, required this.label});
}

class _EgyptianBanknote extends StatelessWidget {
  final _Banknote note;
  const _EgyptianBanknote({required this.note});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: note.w,
      height: note.w * 0.55,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [note.light, note.color]),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white.withOpacity(0.5)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(note.value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
              const Text('البنك المركزي المصري', style: TextStyle(color: Colors.white, fontSize: 6, fontWeight: FontWeight.bold)),
            ],
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(note.label, style: const TextStyle(color: Colors.white, fontSize: 7, fontWeight: FontWeight.bold)),
              Text('${note.value} EGP', style: const TextStyle(color: Colors.white, fontSize: 7, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
}
