import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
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
      theme: AppTheme.lightTheme,
      home: const LockScreen(), // يبدأ بشاشة القفل دايماً
    );
  }
}
