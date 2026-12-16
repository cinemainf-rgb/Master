import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrivacyService {
  static final ValueNotifier<bool> hide = ValueNotifier(false);

  static Future<void> init() async {
    final sp = await SharedPreferences.getInstance();
    hide.value = sp.getBool('hide_numbers') ?? false;
  }

  static Future<void> toggle() async {
    hide.value = !hide.value;
    final sp = await SharedPreferences.getInstance();
    await sp.setBool('hide_numbers', hide.value);
  }
}
