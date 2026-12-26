import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/language_service.dart';
import '../../core/services/sms_inbox_reader.dart';
import '../../core/services/theme_service.dart';
import '../dashboard/dashboard_screen.dart';
import '../matches/matches_screen.dart';
import '../reports/reports_screen.dart';
import '../services/services_screen.dart';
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
  void initState() {
    super.initState();
    _autoSync();
  }

  Future<void> _autoSync() async {
    await Future.delayed(const Duration(milliseconds: 800));
    try {
      await SmsInboxReader.syncSilently();
      _dashboardKey.currentState?.loadData();
    } catch (_) {}
  }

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
              const MatchesScreen(),
              const ServicesScreen(),
              const ReportsScreen(),
              const SettingsScreen(),
            ];

            final items = [
              BottomNavigationBarItem(
                icon: const Icon(Icons.home_filled),
                label: LanguageService.tr('الرئيسية', 'Home'),
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.sports_soccer),
                label: LanguageService.tr('المباريات', 'Matches'),
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.grid_view_rounded),
                label: LanguageService.tr('خدمات', 'Services'),
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.bar_chart_rounded),
                label: LanguageService.tr('تقارير', 'Reports'),
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.person),
                label: LanguageService.tr('الحساب', 'Account'),
              ),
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
                backgroundColor: ThemeService.bg(context),
                body: IndexedStack(
                  index: _currentIndex,
                  children: pages,
                ),
                bottomNavigationBar: Container(
                  decoration: BoxDecoration(
                    color: ThemeService.card(context),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, -5),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    child: BottomNavigationBar(
                      currentIndex: _currentIndex,
                      backgroundColor: ThemeService.card(context),
                      selectedItemColor:
                          isDark ? AppColors.gold : AppColors.primary,
                      unselectedItemColor:
                          isDark ? const Color(0xFF6B8A86) : Colors.grey,
                      type: BottomNavigationBarType.fixed,
                      elevation: 0,
                      selectedFontSize: 11,
                      unselectedFontSize: 10,
                      onTap: (index) {
                        setState(() => _currentIndex = index);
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
