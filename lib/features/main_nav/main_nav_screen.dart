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
    await Future.delayed(const Duration(milliseconds: 900));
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
              _NavItem(
                icon: Icons.home_rounded,
                label: LanguageService.tr('الرئيسية', 'Home'),
              ),
              _NavItem(
                icon: Icons.sports_soccer_rounded,
                label: LanguageService.tr('المباريات', 'Matches'),
              ),
              _NavItem(
                icon: Icons.grid_view_rounded,
                label: LanguageService.tr('خدمات', 'Services'),
              ),
              _NavItem(
                icon: Icons.bar_chart_rounded,
                label: LanguageService.tr('تقارير', 'Reports'),
              ),
              _NavItem(
                icon: Icons.person_rounded,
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
                bottomNavigationBar: _buildBottomBar(items, isDark),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBottomBar(List<_NavItem> items, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: ThemeService.surface(context),
        border: Border(
          top: BorderSide(
            color: ThemeService.border(context),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.4 : 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: List.generate(items.length, (i) {
              final selected = _currentIndex == i;
              final item = items[i];
              return Expanded(
                child: InkWell(
                  onTap: () {
                    setState(() => _currentIndex = i);
                    _dashboardKey.currentState?.loadData();
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary.withOpacity(isDark ? 0.18 : 0.12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.icon,
                          size: 22,
                          color: selected
                              ? AppColors.primary
                              : ThemeService.textMuted(context),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.label,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight:
                                selected ? FontWeight.w800 : FontWeight.w500,
                            color: selected
                                ? AppColors.primary
                                : ThemeService.textMuted(context),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  _NavItem({required this.icon, required this.label});
}
