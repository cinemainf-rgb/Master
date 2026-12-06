import 'package:hive_flutter/hive_flutter.dart';

class DbService {
  static const String settingsBox = 'settings';
  static const String productsBox = 'products';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(settingsBox);
    await Hive.openBox(productsBox);
  }
}
