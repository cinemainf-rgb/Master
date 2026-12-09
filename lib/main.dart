import 'package:flutter/material.dart';
import 'core/constants/app_colors.dart';
import 'core/services/db_service.dart';
import 'features/auth/lock_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DbService.init();
  runApp(const FazlakaApp());
}

class FazlakaApp extends StatelessWidget {
  const FazlakaApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fazlaka Master',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light, // 🌟 الوضع الفاتح
        scaffoldBackgroundColor: AppColors.background,
        primaryColor: AppColors.primary,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent, 
          elevation: 0, 
          iconTheme: IconThemeData(color: AppColors.primary),
          titleTextStyle: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
      home: const LockScreen(),
    );
  }
}
