import 'package:flutter/material.dart';
import 'core/constants/app_colors.dart';
import 'core/services/auto_backup_service.dart';
import 'core/services/db_service.dart';
import 'core/services/language_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/privacy_service.dart';
import 'core/services/theme_service.dart';
import 'features/auth/lock_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DbService.init();
  await LanguageService.init();
  await ThemeService.init();
  await PrivacyService.init();
  await NotificationService.init();
  AutoBackupService.checkAndRun();
  NotificationService.checkAndNotify();
  runApp(const FazlakaApp());
}

class FazlakaApp extends StatelessWidget {
  const FazlakaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: LanguageService.isEnglish,
      builder: (context, isEnglish, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: ThemeService.isDark,
          builder: (context, isDark, __) {
            return MaterialApp(
              title: 'Fazlaka Master',
              debugShowCheckedModeBanner: false,
              builder: (context, widget) {
                return Directionality(
                  textDirection: isEnglish ? TextDirection.ltr : TextDirection.rtl,
                  child: widget!,
                );
              },
              theme: ThemeData(
                brightness: isDark ? Brightness.dark : Brightness.light,
                scaffoldBackgroundColor: isDark
                    ? const Color(0xFF062E2A)
                    : const Color(0xFFF0FDF9),
                primaryColor: AppColors.primary,
                colorScheme: ColorScheme.fromSeed(
                  seedColor: AppColors.primary,
                  brightness: isDark ? Brightness.dark : Brightness.light,
                ),
                appBarTheme: AppBarThemeData(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  iconTheme: IconThemeData(
                    color: isDark ? const Color(0xFFE3FFF6) : AppColors.primary,
                  ),
                ),
                pageTransitionsTheme: const PageTransitionsTheme(
                  builders: {
                    TargetPlatform.android: CupertinoPageTransitionsBuilder(),
                    TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
                  },
                ),
              ),
              home: const LockScreen(),
            );
          },
        );
      },
    );
  }
}
