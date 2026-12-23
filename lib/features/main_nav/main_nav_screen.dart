import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/language_service.dart';
import '../../core/services/theme_service.dart';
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
    return ValueListenableBuilder<bool>(
      valueListenable: LanguageService.isEnglish,
      builder: (context, isEn, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: ThemeService.isDark,
          builder: (context, isDark, __) {
            final pages = [
              DashboardScreen(key: _dashboardKey),
              const ServicesScreen(),
              const ReportsScreen(),
              const SettingsScreen(),
            ];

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
                  children: isEn ? pages : pages.reversed.toList(),
                ),
                bottomNavigationBar: Container(
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
                  ),
                  child: SafeArea(
                    child: BottomNavigationBar(
                      currentIndex: isEn ? _currentIndex : 3 - _currentIndex,
                      backgroundColor: AppColors.card,
                      selectedItemColor: isDark ? AppColors.gold : AppColors.primary,
                      unselectedItemColor: isDark ? const Color(0xFF6B8A86) : Colors.grey,
                      type: BottomNavigationBarType.fixed,
                      elevation: 0,
                      onTap: (index) {
                        final realIndex = isEn ? index : 3 - index;
                        setState(() => _currentIndex = realIndex);
                        _dashboardKey.currentState?.loadData();
                      },
                      items: items,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
