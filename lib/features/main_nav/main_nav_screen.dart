import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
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
  
  // 🌟 مفتاح سحري عشان ننادي على الداشبورد ونحدثها
  final GlobalKey<DashboardScreenState> _dashboardKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentIndex, 
        children: [
          DashboardScreen(key: _dashboardKey), // 🌟 ربطنا المفتاح هنا
          const ServicesScreen(),
          const ReportsScreen(),
          const SettingsScreen(),
        ]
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
              setState(() => _currentIndex = index);
              // 🌟 لو داس على الرئيسية، نحدث الداتا
              if (index == 0) {
                _dashboardKey.currentState?.loadData();
              }
            },
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: 'الرئيسية'),
              BottomNavigationBarItem(icon: Icon(Icons.grid_view_rounded), label: 'خدمات'),
              BottomNavigationBarItem(icon: Icon(Icons.bar_chart_rounded), label: 'تقارير'),
              BottomNavigationBarItem(icon: Icon(Icons.person), label: 'الحساب'),
            ],
          ),
        ),
      ),
    );
  }
}
