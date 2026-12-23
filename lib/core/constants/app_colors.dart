import 'package:flutter/material.dart';
import '../services/theme_service.dart';

class AppColors {
  // ===== ألوان ثابتة =====
  static const Color primary = Color(0xFF00B8A9);
  static const Color primaryDark = Color(0xFF00948A);
  static const Color primaryLight = Color(0xFF7EDDD2);

  static const Color gold = Color(0xFFD4AF37);
  static const Color goldLight = Color(0xFFFFF2B0);

  static const Color success = Color(0xFF2E7D32);
  static const Color error = Color(0xFFD32F2F);
  static const Color warning = Color(0xFFED6C02);

  // ===== ألوان ديناميكية (حسب الوضع) =====
  static Color get background =>
      ThemeService.isDark.value ? const Color(0xFF062E2A) : const Color(0xFFF0FDF9);

  static Color get card =>
      ThemeService.isDark.value ? const Color(0xFF0B3D3A) : Colors.white;

  static Color get cardMint =>
      ThemeService.isDark.value ? const Color(0xFF114B47) : const Color(0xFFCFF7EC);

  static Color get cardMint2 =>
      ThemeService.isDark.value ? const Color(0xFF0E3F3B) : const Color(0xFFE3FFF6);

  static Color get petrol =>
      ThemeService.isDark.value ? const Color(0xFFE3FFF6) : const Color(0xFF0B3D3A);

  static Color get petrolSoft =>
      ThemeService.isDark.value ? const Color(0xFFB8D8D2) : const Color(0xFF14524D);

  static Color get textDark =>
      ThemeService.isDark.value ? const Color(0xFFE3FFF6) : const Color(0xFF0B3D3A);

  static Color get textLight =>
      ThemeService.isDark.value ? const Color(0xFF9DB8B4) : const Color(0xFF757575);

  static Color get border =>
      ThemeService.isDark.value ? const Color(0xFF1F5F5A) : Colors.black12;

  static Color get divider =>
      ThemeService.isDark.value ? const Color(0xFF1F5F5A) : Colors.black12;
}
