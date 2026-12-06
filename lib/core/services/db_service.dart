import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import '../../data/models/wallet.dart';
import '../../data/models/customer.dart';
import '../../data/models/transaction.dart';
import '../../data/models/product.dart';
import '../../data/models/expense.dart';
import '../../data/models/audit_log.dart';

class DbService {
  static const String settingsBox = 'settings';
  static const String walletsBox = 'wallets';
  static const String customersBox = 'customers';
  static const String transactionsBox = 'transactions';
  static const String productsBox = 'products';
  static const String expensesBox = 'expenses';
  static const String auditLogsBox = 'audit_logs';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(settingsBox);
    await Hive.openBox(walletsBox);
    await Hive.openBox(customersBox);
    await Hive.openBox(transactionsBox);
    await Hive.openBox(productsBox);
    await Hive.openBox(expensesBox);
    await Hive.openBox(auditLogsBox);
  }

  static String getCurrentMonthKey() => DateFormat('MM-yyyy').format(DateTime.now());

  static double getCash() => (Hive.box(settingsBox).get('cash', defaultValue: 0.0) as num).toDouble();
  static Future<void> setCash(double amount) async => await Hive.box(settingsBox).put('cash', amount);

  static bool isAppLocked() => Hive.box(settingsBox).get('is_locked', defaultValue: true);
  static Future<void> setAppLocked(bool locked) async => await Hive.box(settingsBox).put('is_locked', locked);
  static String getAppPin() => Hive.box(settingsBox).get('app_pin', defaultValue: '1234');
  static Future<void> setAppPin(String pin) async => await Hive.box(settingsBox).put('app_pin', pin);

  // 🌟 المحافظ
  static List<Wallet> getWallets() => Hive.box(walletsBox).values.map((e) => Wallet.fromMap(e)).toList();
  static Future<void> saveWallet(Wallet wallet) async => await Hive.box(walletsBox).put(wallet.id, wallet.toMap());
  static Future<void> deleteWallet(String id) async => await Hive.box(walletsBox).delete(id);

  static Future<String?> processWalletOp(Wallet wallet, bool isIn, double amount, double fee) async {
    if (!isIn) {
      if (amount > wallet.balance) return 'رصيد المحفظة لا يكفي!';
      if (amount > wallet.remainingLimit) return 'تجاوزت الليمت الشهري!';
      wallet.balance -= amount;
      wallet.usedLimit += amount;
      await setCash(getCash() + amount + fee); // النقدية تزيد (الصادر + العمولة)
    } else {
      wallet.balance += amount;
      await setCash(getCash() - (amount - fee)); // النقدية تنقص (الوارد - العمولة)
    }
    await saveWallet(wallet);
    
    final t = Transaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: isIn ? 'WALLET_IN' : 'WALLET_OUT',
      amount: amount, profit: fee,
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()), method: 'WALLET',
    );
    await Hive.box(transactionsBox).put(t.id, t.toMap());
    return null;
  }

  // 🌟 المنتجات
  static List<Product> getProducts() => Hive.box(productsBox).values.map((e) => Product.fromMap(e)).toList();
  static Future<void> saveProduct(Product product) async => await Hive.box(productsBox).put(product.id, product.toMap());
  static Future<void> deleteProduct(String id) async {
    await Hive.box(productsBox).delete(id);
    await addAuditLog('حذف منتج', 'تم حذف منتج برقم $id'); // تسجيل في السجل
  }

  // 🌟 الكاشير
  static Future<void> processSale(Map<String, int> cart, String payMethod, double total, double profit) async {
    for (var entry in cart.entries) {
      final pBox = Hive.box(productsBox);
      final pMap = pBox.get(entry.key);
      if (pMap != null) {
        Product p = Product.fromMap(pMap);
        p.qty -= entry.value;
        await saveProduct(p);
      }
    }
    if (payMethod == 'CASH') await setCash(getCash() + total);
    
    final t = Transaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: 'SALE', amount: total, profit: profit,
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()), method: payMethod,
    );
    await Hive.box(transactionsBox).put(t.id, t.toMap());
  }

  // 🌟 العملاء
  static List<Customer> getCustomers() => Hive.box(customersBox).values.map((e) => Customer.fromMap(e)).toList();
  static Future<void> saveCustomer(Customer customer) async => await Hive.box(customersBox).put(customer.id, customer.toMap());
  static Future<void> payCustomerDebt(String customerId, double amount) async {
    final box = Hive.box(customersBox);
    final map = box.get(customerId);
    if (map != null) {
      Customer c = Customer.fromMap(map);
      c.paidAmount += amount;
      await saveCustomer(c);
      await setCash(getCash() + amount);
    }
  }

  // 🌟 المصروفات
  static List<Expense> getExpenses() => Hive.box(expensesBox).values.map((e) => Expense.fromMap(e)).toList();
  static Future<void> addExpense(Expense expense) async {
    await Hive.box(expensesBox).put(expense.id, expense.toMap());
    await setCash(getCash() - expense.amount); 
    final t = Transaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: 'EXPENSE', amount: expense.amount, profit: 0,
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()), method: 'CASH',
    );
    await Hive.box(transactionsBox).put(t.id, t.toMap());
  }
  static double getTotalExpenses() => getExpenses().fold(0.0, (sum, e) => sum + e.amount);

  // 🌟 سجل التعديلات
  static Future<void> addAuditLog(String action, String details) async {
    final log = AuditLog(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      action: action,
      details: details,
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
    );
    await Hive.box(auditLogsBox).put(log.id, log.toMap());
  }
  static List<AuditLog> getAuditLogs() => Hive.box(auditLogsBox).values.map((e) => AuditLog.fromMap(e)).toList().reversed.toList();

  static Future<void> closeMonth() async {
    await Hive.box(transactionsBox).clear();
    await Hive.box(expensesBox).clear();
  }
}
