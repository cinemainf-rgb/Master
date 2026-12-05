import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import '../../data/models/wallet.dart';
import '../../data/models/product.dart'; // 🌟 ضفنا المنتجات

class DbService {
  static const String settingsBox = 'settings';
  static const String walletsBox = 'wallets';
  static const String operationsBox = 'operations';
  static const String productsBox = 'products'; // 🌟 صندوق المنتجات

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(settingsBox);
    await Hive.openBox(walletsBox);
    await Hive.openBox(operationsBox);
    await Hive.openBox(productsBox); // 🌟 فتحنا الصندوق
  }

  static String getCurrentMonthKey() {
    return DateFormat('MM-yyyy').format(DateTime.now());
  }

  // ===== إعدادات القفل =====
  static bool isAppLocked() => Hive.box(settingsBox).get('is_locked', defaultValue: true);
  static Future<void> setAppLocked(bool locked) async => await Hive.box(settingsBox).put('is_locked', locked);

  // ===== الخزنة (الكاش) =====
  static double getCash() => (Hive.box(settingsBox).get('cash', defaultValue: 0.0) as num).toDouble();
  static Future<void> setCash(double amount) async => await Hive.box(settingsBox).put('cash', amount);

  // إخفاء الأرقام
  static bool isBalanceHidden() => Hive.box(settingsBox).get('hide_balance', defaultValue: false);
  static Future<void> setBalanceHidden(bool hidden) async => await Hive.box(settingsBox).put('hide_balance', hidden);

  // ===== المحافظ =====
  static List<Wallet> getWallets() => Hive.box(walletsBox).values.map((e) => Wallet.fromMap(e)).toList();
  static Future<void> saveWallet(Wallet wallet) async => await Hive.box(walletsBox).put(wallet.id, wallet.toMap());
  static Future<void> deleteWallet(String id) async => await Hive.box(walletsBox).delete(id);

  // ===== المنتجات (المخزون) =====
  static List<Product> getProducts() => Hive.box(productsBox).values.map((e) => Product.fromMap(e)).toList();
  static Future<void> saveProduct(Product product) async => await Hive.box(productsBox).put(product.id, product.toMap());
  static Future<void> deleteProduct(String id) async => await Hive.box(productsBox).delete(id);

  // ===== تسجيل حركة في السجل =====
  static Future<void> addOperation(Map<String, dynamic> op) async => await Hive.box(operationsBox).add(op);
}
