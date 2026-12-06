import 'package:flutter/material.dart';
import 'core/constants/app_colors.dart';
import 'core/services/db_service.dart';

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
        scaffoldBackgroundColor: AppColors.background,
        primaryColor: AppColors.primary,
        appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent, elevation: 0, iconTheme: IconThemeData(color: AppColors.primary)),
      ),
      home: const Scaffold(body: Center(child: Text('جاهز للبدء', style: TextStyle(color: AppColors.primary)))),
    );
  }
}
