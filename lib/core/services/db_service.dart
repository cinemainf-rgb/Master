import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import '../../data/models/wallet.dart';
import '../../data/models/customer.dart';
import '../../data/models/transaction.dart';
import '../../data/models/product.dart';

class DbService {
  static const String settingsBox = 'settings';
  static const String walletsBox = 'wallets';
  static const String customersBox = 'customers';
  static const String transactionsBox = 'transactions';
  static const String productsBox = 'products';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(settingsBox);
    await Hive.openBox(walletsBox);
    await Hive.openBox(customersBox);
    await Hive.openBox(transactionsBox);
    await Hive.openBox(productsBox);
  }

  static String getCurrentMonthKey() => DateFormat('MM-yyyy').format(DateTime.now());

  static double getCash() => (Hive.box(settingsBox).get('cash', defaultValue: 0.0) as num).toDouble();
  static Future<void> setCash(double amount) async => await Hive.box(settingsBox).put('cash', amount);

  static bool isAppLocked() => Hive.box(settingsBox).get('is_locked', defaultValue: true);
  static Future<void> setAppLocked(bool locked) async => await Hive.box(settingsBox).put('is_locked', locked);

  // 🌟 دوال المنتجات
  static List<Product> getProducts() {
    return Hive.box(productsBox).values.map((e) => Product.fromMap(e)).toList();
  }

  static Future<void> saveProduct(Product product) async {
    await Hive.box(productsBox).put(product.id, product.toMap());
  }

  static Future<void> deleteProduct(String id) async {
    await Hive.box(productsBox).delete(id);
  }
}
