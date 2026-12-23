import 'package:flutter/foundation.dart';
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
}
