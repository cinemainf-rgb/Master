import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_colors.dart';

class ThemeService {
  static final ValueNotifier<bool> isDark = ValueNotifier(true);

  static Future<void> init() async {
    final sp = await SharedPreferences.getInstance();
    isDark.value = sp.getBool('is_dark') ?? true;
  }

  static Future<void> toggle() async {
    isDark.value = !isDark.value;
    final sp = await SharedPreferences.getInstance();
    await sp.setBool('is_dark', isDark.value);
  }

  // ═══════ Modern API ═══════
  static Color bg(BuildContext context) => isDark.value ? AppColors.bg : AppColors.lightBg;
  static Color surface(BuildContext context) => isDark.value ? AppColors.surface : AppColors.lightSurface;
  static Color surfaceHigh(BuildContext context) => isDark.value ? AppColors.surfaceHigh : AppColors.lightSurfaceMint;
  static Color text(BuildContext context) => isDark.value ? AppColors.text : AppColors.lightText;
  static Color textMuted(BuildContext context) => isDark.value ? AppColors.textMuted : AppColors.lightTextMuted;
  static Color border(BuildContext context) => isDark.value ? AppColors.border : AppColors.lightBorder;

  // ═══════ Legacy API (للتوافق) ═══════
  static Color card(BuildContext context) => surface(context);
  static Color cardMint(BuildContext context) => surfaceHigh(context);
  static Color cardMint2(BuildContext context) => surfaceHigh(context);
  static Color textLight(BuildContext context) => textMuted(context);
}
