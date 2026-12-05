import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../home/home_screen.dart';
import '../cards/cards_screen.dart';
import '../sales/sales_screen.dart';
import '../account/account_screen.dart';
import '../auth/login_screen.dart'; // تأكد إن المسار ده صح

class MainNavScreen extends StatefulWidget {
  final String host, user, pass;
  const MainNavScreen({super.key, required this.host, required this.user, required this.pass});
  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('FAZLAKA'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: AppColors.error),
            onPressed: () {
              // شلنا كلمة const من هنا
              Navigator.pushReplacement(
                context, 
                MaterialPageRoute(builder: (_) => LoginScreen())
              );
            },
          )
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: [
          HomeScreen(host: widget.host, user: widget.user, pass: widget.pass),
          CardsScreen(host: widget.host, user: widget.user, pass: widget.pass),
          const SalesScreen(),
          const AccountScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        backgroundColor: AppColors.card,
        selectedItemColor: AppColors.gold,
        unselectedItemColor: AppColors.textSecondary,
        type: BottomNavigationBarType.fixed,
        onTap: (i) => setState(() => _tab = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'الرئيسية'),
          BottomNavigationBarItem(icon: Icon(Icons.card_membership), label: 'الكروت'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'المبيعات'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'الحساب'),
        ],
      ),
    );
  }
}
