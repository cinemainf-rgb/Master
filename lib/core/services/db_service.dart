import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

class DbService {
  static const String settingsBox = 'settings';
  static const String walletsBox = 'wallets';
  static const String productsBox = 'products';
  static const String debtsBox = 'debts';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(settingsBox);
    await Hive.openBox(walletsBox);
    await Hive.openBox(productsBox);
    await Hive.openBox(debtsBox);
  }

  // دالة بتجيب الشهر الحالي (لليمت)
  static String getCurrentMonthKey() {
    return DateFormat('MM-yyyy').format(DateTime.now());
  }

  // إعدادات القفل
  static bool isAppLocked() {
    return Hive.box(settingsBox).get('is_locked', defaultValue: true);
  }

  static Future<void> setAppLocked(bool locked) async {
    await Hive.box(settingsBox).put('is_locked', locked);
  }
}
