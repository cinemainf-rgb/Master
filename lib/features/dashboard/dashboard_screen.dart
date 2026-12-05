import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../wallets/wallets_screen.dart';
import '../inventory/inventory_screen.dart';
import '../pos/pos_screen.dart';
import '../debts/debts_screen.dart';
import '../network/network_screen.dart';
import '../machines/machines_screen.dart';
import '../settings/settings_screen.dart';
import '../reports/reports_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  double cash = 0.0;
  double wallets = 0.0;
  double expenses = 0.0;
  double netProfit = 0.0;
  
  List<Map<String, dynamic>> _recentOps = [];
  double _totalDebts = 0.0;
  int _activeDebtsCount = 0;
  int _netCardsCount = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      cash = DbService.getCash();
      wallets = DbService.getWallets().fold(0.0, (sum, w) => sum + w.balance);
      expenses = DbService.getTotalExpenses();
      netProfit = (cash + wallets) - expenses; 

      final debts = DbService.getDebts();
      _activeDebtsCount = debts.where((d) => !d.isPaid).length;
      _totalDebts = debts.fold(0.0, (sum, d) => sum + d.remaining);

      final cards = DbService.getNetCards();
      _netCardsCount = cards.length;

      if (Hive.isBoxOpen('operations')) {
        var ops = Hive.box('operations').values.toList().reversed.toList();
        _recentOps = ops.take(4).map((e) => Map<String, dynamic>.from(e)).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(symbol: 'ج', decimalDigits: 0, locale: 'ar_EG');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('FAZLAKA', style: TextStyle(letterSpacing: 2)),
        actions: [
          // 🌟 هنا زرار الإعدادات اللي بيوديك للمزامنة
          IconButton(
            icon: const Icon(Icons.settings, color: AppColors.primary),
            tooltip: 'الإعدادات والمزامنة',
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
              _loadData();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async => _loadData(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTopTabs(),
                const SizedBox(height: 20),
                _buildSummaryCards(formatter),
                const SizedBox(height: 24),
                const Row(
                  children: [
                    Icon(Icons.bolt, color: AppColors.gold, size: 20),
                    SizedBox(width: 8),
                    Text('حركة سريعة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary)),
                  ],
                ),
                const SizedBox(height: 12),
                _buildQuickMovements(formatter),
                const SizedBox(height: 24),
                const Text('تنبيهات تحتاج انتباهك', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary)),
                const SizedBox(height: 12),
                _buildAlerts(formatter),
                const SizedBox(height: 80),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildTopTabs() {
    final tabs = ['الرئيسية', 'الخزينة', 'العملاء', 'المخزون', 'المكن'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: tabs.map((t) {
          bool isSelected = t == 'الرئيسية';
          return GestureDetector(
            onTap: () async {
              if (t == 'الخزينة') {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletsScreen()));
                _loadData();
              } else if (t == 'المخزون') {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const InventoryScreen()));
                _loadData();
              } else if (t == 'العملاء') {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const DebtsScreen()));
                _loadData();
              } else if (t == 'المكن') {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const MachinesScreen()));
                _loadData();
              }
            },
            child: Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isSelected ? AppColors.primary : Colors.black12),
              ),
              child: Text(t, style: TextStyle(color: isSelected ? Colors.white : AppColors.primary, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSummaryCards(NumberFormat formatter) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('الصافي', style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 8),
                Text(formatter.format(netProfit), style: const TextStyle(color: AppColors.gold, fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('المصروفات', style: TextStyle(color: AppColors.textLight, fontSize: 11)),
                const SizedBox(height: 8),
                Text(formatter.format(expenses), style: const TextStyle(color: AppColors.error, fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('السيولة', style: TextStyle(color: AppColors.textLight, fontSize: 11)),
                const SizedBox(height: 8),
                Text(formatter.format(cash + wallets), style: const TextStyle(color: AppColors.success, fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickMovements(NumberFormat formatter) {
    if (_recentOps.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
        child: const Center(child: Text('لا يوجد حركات مسجلة بعد', style: TextStyle(color: AppColors.textLight))),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
      child: Column(
        children: _recentOps.map((op) {
          String title = 'عملية';
          double amount = (op['amount'] as num?)?.toDouble() ?? 0.0;
          bool isIncome = true;

          if (op['type'] == 'SALE') { title = 'مبيعات (كاشير)'; isIncome = true; }
          else if (op['type'] == 'NET_CARD') { title = 'شحن كارت شبكة'; isIncome = true; }
          else if (op['type'] == 'WALLET_IN') { title = 'وارد محفظة'; isIncome = true; }
          else if (op['type'] == 'WALLET_OUT') { title = 'صادر محفظة'; isIncome = false; }
          else if (op['type'] == 'EXPENSE') { title = 'مصروف'; isIncome = false; }

          return _buildMovementRow(
            title, 
            '${isIncome ? '+' : '-'} ${formatter.format(amount)}', 
            isIncome
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMovementRow(String title, String amount, bool isIncome) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w500)),
          Text(amount, style: TextStyle(color: isIncome ? AppColors.success : AppColors.error, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildAlerts(NumberFormat formatter) {
    if (_activeDebtsCount == 0 && _netCardsCount == 0) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.black12)),
        child: const Center(child: Text('لا يوجد تنبيهات حالياً ✅', style: TextStyle(color: AppColors.textLight))),
      );
    }

    return Column(
      children: [
        if (_activeDebtsCount > 0)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFFFFF0F0), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.error.withOpacity(0.3))),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: AppColors.error),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('ديون مستحقة ($_activeDebtsCount)\nإجمالي المتبقي: ${formatter.format(_totalDebts)}', style: const TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.bold)),
                ),
                IconButton(icon: const Icon(Icons.arrow_forward_ios, size: 16, color: AppColors.textLight), onPressed: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => const DebtsScreen()));
                  _loadData();
                }),
              ],
            ),
          ),
        if (_netCardsCount > 0)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFFFFF9E6), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.gold.withOpacity(0.5))),
            child: Row(
              children: [
                const Icon(Icons.wifi, color: AppColors.gold),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('كروت شبكة مسجلة ($_netCardsCount)\nتأكد من مراجعة الكروت المنتهية', style: const TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.bold)),
                ),
                IconButton(icon: const Icon(Icons.arrow_forward_ios, size: 16, color: AppColors.textLight), onPressed: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => const NetworkScreen()));
                  _loadData();
                }),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(Icons.receipt_long, 'التقارير', () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsScreen()));
            _loadData();
          }),
          _buildNavItem(Icons.router, 'الشبكة', () async {
             await Navigator.push(context, MaterialPageRoute(builder: (_) => const NetworkScreen()));
             _loadData();
          }),
          _buildNavItem(Icons.shopping_cart, 'المبيعات', () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => const PosScreen()));
            _loadData();
          }),
          _buildNavItem(Icons.people_alt, 'العملاء', () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => const DebtsScreen()));
            _loadData();
          }),
          _buildNavItem(Icons.account_balance_wallet, 'الخزينة', () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletsScreen()));
            _loadData();
          }),
          _buildNavItem(Icons.home, 'الرئيسية', () {}, isActive: true),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, VoidCallback onTap, {bool isActive = false}) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isActive ? AppColors.gold : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: isActive ? AppColors.primary : Colors.white70, size: 24),
          ),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(color: isActive ? AppColors.gold : Colors.white70, fontSize: 10, fontWeight: isActive ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }
}
