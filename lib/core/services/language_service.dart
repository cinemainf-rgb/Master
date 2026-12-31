import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageService {
  static final ValueNotifier<bool> isEnglish = ValueNotifier(false);

  static Future<void> init() async {
    final sp = await SharedPreferences.getInstance();
    isEnglish.value = sp.getBool('is_english') ?? false;
  }

  static Future<void> toggleLanguage() async {
    isEnglish.value = !isEnglish.value;
    final sp = await SharedPreferences.getInstance();
    await sp.setBool('is_english', isEnglish.value);
  }

  static String tr(String ar, String en) => isEnglish.value ? en : ar;

  static TextDirection get dir =>
      isEnglish.value ? TextDirection.ltr : TextDirection.rtl;
}
