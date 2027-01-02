import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  runApp(const FazlakaApp());

  // بعد runApp — fire and forget
  Future.microtask(() async {
    await AutoBackupService.checkAndRun();
    await NotificationService.checkAndNotify();
  });
}

class FazlakaApp extends StatelessWidget {
  const FazlakaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: LanguageService.isEnglish,
      builder: (context, isEn, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: ThemeService.isDark,
          builder: (context, isDark, __) {
            // تحديث الـ status bar مع تغيير الثيم
            SystemChrome.setSystemUIOverlayStyle(
              SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness:
                    isDark ? Brightness.light : Brightness.dark,
                systemNavigationBarColor:
                    isDark ? AppColors.bg : AppColors.lightBg,
                systemNavigationBarIconBrightness:
                    isDark ? Brightness.light : Brightness.dark,
              ),
            );

            return MaterialApp(
              title: 'Fazlaka Master',
              debugShowCheckedModeBanner: false,
              themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
              darkTheme: _buildTheme(true),
              theme: _buildTheme(false),
              builder: (context, widget) {
                return Directionality(
                  textDirection: isEn ? TextDirection.ltr : TextDirection.rtl,
                  child: widget ?? const SizedBox(),
                );
              },
              home: const LockScreen(),
            );
          },
        );
      },
    );
  }

  ThemeData _buildTheme(bool isDark) {
    final bg = isDark ? AppColors.bg : AppColors.lightBg;
    final surface = isDark ? AppColors.surface : AppColors.lightSurface;
    final text = isDark ? AppColors.text : AppColors.lightText;
    final border = isDark ? AppColors.border : AppColors.lightBorder;
    final muted = isDark ? AppColors.textMuted : AppColors.lightTextMuted;

    final base = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: isDark ? Brightness.dark : Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: bg,
      primaryColor: AppColors.primary,
      colorScheme: base.copyWith(
        surface: surface,
        onSurface: text,
        onSurfaceVariant: muted,
        outline: border,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: text),
        titleTextStyle: TextStyle(
          color: text,
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        labelStyle: TextStyle(color: muted),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.primary),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
