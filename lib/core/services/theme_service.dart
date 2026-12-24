import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeService {
  static final ValueNotifier<bool> isDark = ValueNotifier(false);

  static Future<void> init() async {
    final sp = await SharedPreferences.getInstance();
    isDark.value = sp.getBool('is_dark') ?? false;
  }

  static Future<void> toggle() async {
    isDark.value = !isDark.value;
    final sp = await SharedPreferences.getInstance();
    await sp.setBool('is_dark', isDark.value);
  }

  static Color bg(BuildContext context) =>
      isDark.value ? const Color(0xFF062E2A) : const Color(0xFFF0FDF9);

  static Color card(BuildContext context) =>
      isDark.value ? const Color(0xFF0B3D3A) : Colors.white;

  static Color text(BuildContext context) =>
      isDark.value ? const Color(0xFFE3FFF6) : const Color(0xFF0B3D3A);

  static Color textLight(BuildContext context) =>
      isDark.value ? const Color(0xFF9DB8B4) : const Color(0xFF757575);

  static Color border(BuildContext context) =>
      isDark.value ? const Color(0xFF1F5F5A) : Colors.black12;

  static Color cardMint(BuildContext context) =>
      isDark.value ? const Color(0xFF114B47) : const Color(0xFFCFF7EC);

  static Color cardMint2(BuildContext context) =>
      isDark.value ? const Color(0xFF0E3F3B) : const Color(0xFFE3FFF6);
}
