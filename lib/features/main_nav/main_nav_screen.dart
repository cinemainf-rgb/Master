import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/language_service.dart';
import '../dashboard/dashboard_screen.dart';
import '../services/services_screen.dart';
import '../reports/reports_screen.dart';
import '../settings/settings_screen.dart';

class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});
  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  int _currentIndex = 0;
  final GlobalKey<DashboardScreenState> _dashboardKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final isEn = LanguageService.isEnglish.value;
    final items = [
      BottomNavigationBarItem(icon: const Icon(Icons.home_filled), label: LanguageService.tr('الرئيسية', 'Home')),
      BottomNavigationBarItem(icon: const Icon(Icons.grid_view_rounded), label: LanguageService.tr('خدمات', 'Services')),
      BottomNavigationBarItem(icon: const Icon(Icons.bar_chart_rounded), label: LanguageService.tr('تقارير', 'Reports')),
      BottomNavigationBarItem(icon: const Icon(Icons.person), label: LanguageService.tr('الحساب', 'Account')),
    ];
    return WillPopScope(
      onWillPop: () async {
        if (_currentIndex != 0) {
          setState(() => _currentIndex = 0);
          _dashboardKey.currentState?.loadData();
          return false;
        }
        return true;
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: IndexedStack(
          index: _currentIndex,
          children: [
            DashboardScreen(key: _dashboardKey),
            const ServicesScreen(),
            const ReportsScreen(),
            const SettingsScreen(),
          ],
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
          ),
          child: SafeArea(
            child: BottomNavigationBar(
              currentIndex: _currentIndex,
              backgroundColor: Colors.white,
              selectedItemColor: AppColors.primary,
              unselectedItemColor: Colors.grey,
              type: BottomNavigationBarType.fixed,
              elevation: 0,
              onTap: (index) {
                setState(() => _currentIndex = isEn ? index : 3 - index);
                _dashboardKey.currentState?.loadData();
              },
              items: isEn ? items : items.reversed.toList(),
            ),
          ),
        ),
      ),
    );
  }
}
