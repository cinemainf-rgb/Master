import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import '../../data/models/wallet.dart';
import '../../data/models/product.dart';
import '../../data/models/cart_item.dart';

class DbService {
  static const String settingsBox = 'settings';
  static const String walletsBox = 'wallets';
  static const String operationsBox = 'operations';
  static const String productsBox = 'products';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(settingsBox);
    await Hive.openBox(walletsBox);
    await Hive.openBox(operationsBox);
    await Hive.openBox(productsBox);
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

  static bool isBalanceHidden() => Hive.box(settingsBox).get('hide_balance', defaultValue: false);
  static Future<void> setBalanceHidden(bool hidden) async => await Hive.box(settingsBox).put('hide_balance', hidden);

  // ===== المحافظ =====
  static List<Wallet> getWallets() => Hive.box(walletsBox).values.map((e) => Wallet.fromMap(e)).toList();
  static Future<void> saveWallet(Wallet wallet) async => await Hive.box(walletsBox).put(wallet.id, wallet.toMap());
  static Future<void> deleteWallet(String id) async => await Hive.box(walletsBox).delete(id);

  // ===== المنتجات =====
  static List<Product> getProducts() => Hive.box(productsBox).values.map((e) => Product.fromMap(e)).toList();
  static Future<void> saveProduct(Product product) async => await Hive.box(productsBox).put(product.id, product.toMap());
  static Future<void> deleteProduct(String id) async => await Hive.box(productsBox).delete(id);

  // ===== تسجيل حركة =====
  static Future<void> addOperation(Map<String, dynamic> op) async => await Hive.box(operationsBox).add(op);

  // 🌟 دالة إتمام البيع (بتخصم من المخزون وتزود الخزنة/المحفظة)
  static Future<void> processSale(List<CartItem> cart, String payMethod) async {
    double total = 0;
    
    // 1. خصم الكميات من المخزون
    for (var item in cart) {
      final pBox = Hive.box(productsBox);
      final pMap = pBox.get(item.productId);
      if (pMap != null) {
        Product p = Product.fromMap(pMap);
        p.qty -= item.qty;
        await saveProduct(p);
      }
      total += (item.price * item.qty);
    }

    // 2. إضافة الفلوس (كاش أو محفظة)
    if (payMethod == 'CASH') {
      await setCash(getCash() + total);
    } else {
      final wBox = Hive.box(walletsBox);
      final wMap = wBox.get(payMethod);
      if (wMap != null) {
        Wallet w = Wallet.fromMap(wMap);
        w.balance += total;
        await saveWallet(w);
      }
    }

    // 3. تسجيل العملية
    await addOperation({
      'type': 'SALE',
      'amount': total,
      'payMethod': payMethod,
      'date': DateTime.now().toIso8601String(),
    });
  }
}
