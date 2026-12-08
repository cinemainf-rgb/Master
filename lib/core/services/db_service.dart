import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import '../../data/models/wallet.dart';
import '../../data/models/customer.dart';
import '../../data/models/transaction.dart';
import '../../data/models/product.dart';
import '../../data/models/expense.dart';
import '../../data/models/audit_log.dart';
import '../../data/models/machine.dart';
import '../../data/models/machine_op.dart';
import '../../data/models/net_card.dart';

class DbService {
  static const String settingsBox = 'settings';
  static const String walletsBox = 'wallets';
  static const String customersBox = 'customers';
  static const String transactionsBox = 'transactions';
  static const String productsBox = 'products';
  static const String expensesBox = 'expenses';
  static const String auditLogsBox = 'audit_logs';
  static const String machinesBox = 'machines';
  static const String machineOpsBox = 'machine_ops';
  static const String netCardsBox = 'net_cards';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(settingsBox);
    await Hive.openBox(walletsBox);
    await Hive.openBox(customersBox);
    await Hive.openBox(transactionsBox);
    await Hive.openBox(productsBox);
    await Hive.openBox(expensesBox);
    await Hive.openBox(auditLogsBox);
    await Hive.openBox(machinesBox);
    await Hive.openBox(machineOpsBox);
    await Hive.openBox(netCardsBox);
  }

  static String getCurrentMonthKey() => DateFormat('MM-yyyy').format(DateTime.now());
  static double getCash() => (Hive.box(settingsBox).get('cash', defaultValue: 0.0) as num).toDouble();
  static Future<void> setCash(double amount) async => await Hive.box(settingsBox).put('cash', amount);
  
  static bool isAppLocked() => Hive.box(settingsBox).get('is_locked', defaultValue: true);
  static Future<void> setAppLocked(bool locked) async => await Hive.box(settingsBox).put('is_locked', locked);
  
  static String getAppPin() => Hive.box(settingsBox).get('app_pin', defaultValue: '1234');
  static Future<void> setAppPin(String pin) async => await Hive.box(settingsBox).put('app_pin', pin);

  // ===== المحافظ =====
  static List<Wallet> getWallets() => Hive.box(walletsBox).values.map((e) => Wallet.fromMap(e)).toList();
  static Future<void> saveWallet(Wallet wallet) async => await Hive.box(walletsBox).put(wallet.id, wallet.toMap());
  static Future<void> deleteWallet(String id) async => await Hive.box(walletsBox).delete(id);
  
  static Future<String?> processWalletOp(Wallet wallet, bool isIn, double amount, double fee) async {
    if (!isIn) {
      if (amount > wallet.balance) return 'رصيد المحفظة لا يكفي!';
      if (amount > wallet.remainingLimit) return 'تجاوزت الليمت الشهري!';
      wallet.balance -= amount;
      wallet.usedLimit += amount;
      await setCash(getCash() + amount + fee); 
    } else {
      wallet.balance += amount;
      await setCash(getCash() - (amount - fee)); 
    }
    await saveWallet(wallet);
    
    final t = Transaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(), 
      type: isIn ? 'WALLET_IN' : 'WALLET_OUT', 
      amount: amount, profit: fee, 
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()), 
      method: 'WALLET',
      referenceId: wallet.id,
    );
    await Hive.box(transactionsBox).put(t.id, t.toMap());
    return null;
  }

  static Future<String?> updateWalletOp(String opId, String walletId, bool isIn, double oldAmount, double oldFee, double newAmount, double newFee) async {
    final wBox = Hive.box(walletsBox);
    final wMap = wBox.get(walletId);
    if (wMap == null) return 'المحفظة غير موجودة';

    Wallet wallet = Wallet.fromMap(wMap);
    double projectedBalance = wallet.balance;
    double projectedUsedLimit = wallet.usedLimit;
    double projectedCash = getCash();

    if (isIn) {
      projectedBalance -= oldAmount;
      projectedCash += (oldAmount - oldFee);
    } else {
      projectedBalance += oldAmount;
      projectedUsedLimit -= oldAmount;
      projectedCash -= (oldAmount + oldFee);
    }

    if (!isIn) {
      double remainingAfterRevert = wallet.limit > 0 ? (wallet.limit - projectedUsedLimit) : 999999999;
      if (newAmount > projectedBalance) return 'رصيد المحفظة لا يكفي للتعديل!';
      if (wallet.limit > 0 && newAmount > remainingAfterRevert) return 'تجاوزت الليمت الشهري للتعديل!';
    }

    if (isIn) {
      projectedBalance += newAmount;
      projectedCash -= (newAmount - newFee);
    } else {
      projectedBalance -= newAmount;
      projectedUsedLimit += newAmount;
      projectedCash += (newAmount + newFee);
    }

    wallet.balance = projectedBalance;
    wallet.usedLimit = projectedUsedLimit;
    await saveWallet(wallet);
    await setCash(projectedCash);

    final tBox = Hive.box(transactionsBox);
    final oldOpMap = tBox.get(opId);
    if (oldOpMap != null) {
      Transaction oldOp = Transaction.fromMap(oldOpMap);
      Transaction newOp = Transaction(
        id: oldOp.id, type: oldOp.type, amount: newAmount, profit: newFee,
        date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()), 
        method: oldOp.method, referenceId: oldOp.referenceId,
      );
      await tBox.put(opId, newOp.toMap());
    }
    await addAuditLog('تعديل حركة محفظة', 'تم تعديل حركة ${isIn ? "وارد" : "صادر"} من $oldAmount إلى $newAmount');
    return null;
  }

  static Future<void> deleteWalletOp(String opId, String walletId, bool isIn, double amount, double fee) async {
    final tBox = Hive.box(transactionsBox);
    final wBox = Hive.box(walletsBox);
    final wMap = wBox.get(walletId);
    
    if (wMap != null) {
      Wallet wallet = Wallet.fromMap(wMap);
      if (isIn) {
        wallet.balance -= amount;
        await setCash(getCash() + (amount - fee));
      } else {
        wallet.balance += amount;
        wallet.usedLimit -= amount;
        await setCash(getCash() - (amount + fee));
      }
      await saveWallet(wallet);
      await tBox.delete(opId);
      await addAuditLog('حذف حركة محفظة', 'تم حذف حركة ${isIn ? "وارد" : "صادر"} بمبلغ $amount');
    }
  }

  // ===== المنتجات =====
  static List<Product> getProducts() => Hive.box(productsBox).values.map((e) => Product.fromMap(e)).toList();
  static Future<void> saveProduct(Product product) async => await Hive.box(productsBox).put(product.id, product.toMap());
  static Future<void> deleteProduct(String id) async {
    await Hive.box(productsBox).delete(id);
    await addAuditLog('حذف منتج', 'تم حذف منتج برقم $id');
  }

  // ===== الكاشير =====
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
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()), 
      method: payMethod, referenceId: 'POS',
    );
    await Hive.box(transactionsBox).put(t.id, t.toMap());
  }

  // ===== العملاء =====
  static List<Customer> getCustomers() => Hive.box(customersBox).values.map((e) => Customer.fromMap(e)).toList();
  static Future<void> saveCustomer(Customer customer) async => await Hive.box(customersBox).put(customer.id, customer.toMap());
  
  static Future<void> addCustomerDebt(Customer customer, double amount, String note) async {
    customer.totalDebt += amount;
    await saveCustomer(customer);
    final t = Transaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(), type: 'DEBT_ADD',
      amount: amount, profit: 0, date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
      method: 'CUSTOMER', referenceId: customer.id,
    );
    await Hive.box(transactionsBox).put(t.id, t.toMap());
  }

  static Future<void> payCustomerDebt(String customerId, double amount) async {
    final box = Hive.box(customersBox);
    final map = box.get(customerId);
    if (map != null) {
      Customer c = Customer.fromMap(map);
      c.paidAmount += amount;
      await saveCustomer(c);
      await setCash(getCash() + amount);
      final t = Transaction(
        id: DateTime.now().millisecondsSinceEpoch.toString(), type: 'DEBT_PAY',
        amount: amount, profit: 0, date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
        method: 'CUSTOMER', referenceId: customerId,
      );
      await Hive.box(transactionsBox).put(t.id, t.toMap());
    }
  }

  // ===== المصروفات =====
  static List<Expense> getExpenses() => Hive.box(expensesBox).values.map((e) => Expense.fromMap(e)).toList();
  static Future<void> addExpense(Expense expense) async {
    await Hive.box(expensesBox).put(expense.id, expense.toMap());
    await setCash(getCash() - expense.amount); 
    final t = Transaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(), type: 'EXPENSE', 
      amount: expense.amount, profit: 0, 
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()), 
      method: 'CASH', referenceId: 'EXPENSE',
    );
    await Hive.box(transactionsBox).put(t.id, t.toMap());
  }
  static double getTotalExpenses() => getExpenses().fold(0.0, (sum, e) => sum + e.amount);

  // ===== المكن (الدفع الإلكتروني) =====
  static List<Machine> getMachines() => Hive.box(machinesBox).values.map((e) => Machine.fromMap(e)).toList();
  static Future<void> saveMachine(Machine machine) async => await Hive.box(machinesBox).put(machine.id, machine.toMap());
  
  // 🌟 دالة تسجيل عملية المكنة (مع خصم المبلغ الإجمالي وإضافة العمولة وطريقة الدفع)
  static Future<void> addMachineOp(
    String machineId, 
    String service, 
    String number, 
    double grossAmount, 
    double commission,
    String paymentMethod, 
    String? walletId, 
    String? customerId
  ) async {
    final mBox = Hive.box(machinesBox);
    final mMap = mBox.get(machineId);
    
    if (mMap != null) {
      Machine machine = Machine.fromMap(mMap);
      // المكنة بتتخصم منها التكلفة الإجمالية للخدمة (143)
      machine.balance -= grossAmount; 
      // العمولة بتتسجل كربح للمكنة
      machine.totalCommission += commission; 
      await saveMachine(machine);

      double totalCollected = grossAmount + commission;

      // توزيع الفلوس حسب طريقة الدفع
      if (paymentMethod == 'كاش') {
        await setCash(getCash() + totalCollected); 
      } else if (paymentMethod == 'محفظة' && walletId != null) {
        final wBox = Hive.box(walletsBox);
        final wMap = wBox.get(walletId);
        if (wMap != null) {
          Wallet w = Wallet.fromMap(wMap);
          w.balance += totalCollected;
          await saveWallet(w);
        }
      } else if (paymentMethod == 'أجل' && customerId != null) {
        final cBox = Hive.box(customersBox);
        final cMap = cBox.get(customerId);
        if (cMap != null) {
          Customer c = Customer.fromMap(cMap);
          c.totalDebt += totalCollected;
          await saveCustomer(c);
        }
      }
      
      final op = MachineOp(
        id: DateTime.now().millisecondsSinceEpoch.toString(), 
        machineId: machineId, service: service, amount: grossAmount, commission: commission, 
        date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
      );
      await Hive.box(machineOpsBox).put(op.id, op.toMap());
      
      final t = Transaction(
        id: DateTime.now().millisecondsSinceEpoch.toString(), 
        type: 'MACHINE', amount: totalCollected, profit: commission, 
        date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()), 
        method: paymentMethod, referenceId: machineId,
      );
      await Hive.box(transactionsBox).put(t.id, t.toMap());
      await addAuditLog('عملية مكنة', 'تم تنفيذ $service بمبلغ $grossAmount وعمولة $commission');
    }
  }

  static Future<void> rechargeMachine(String machineId, double amount) async {
    final mBox = Hive.box(machinesBox);
    final mMap = mBox.get(machineId);
    if (mMap != null) {
      Machine machine = Machine.fromMap(mMap);
      machine.balance += amount;
      await saveMachine(machine);
      await setCash(getCash() - amount); 
    }
  }

  // ===== كروت الشبكة =====
  static List<NetCard> getNetCards() => Hive.box(netCardsBox).values.map((e) => NetCard.fromMap(e)).toList();
  static Future<void> saveNetCard(NetCard card) async => await Hive.box(netCardsBox).put(card.id, card.toMap());
  
  static Future<void> sellNetCard(double price) async {
    await setCash(getCash() + price);
    final t = Transaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(), 
      type: 'NET_CARD', amount: price, profit: price, 
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()), 
      method: 'CASH', referenceId: 'NET_CARD',
    );
    await Hive.box(transactionsBox).put(t.id, t.toMap());
  }

  // ===== سجل التعديلات =====
  static Future<void> addAuditLog(String action, String details) async {
    final log = AuditLog(
      id: DateTime.now().millisecondsSinceEpoch.toString(), action: action, details: details, 
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())
    );
    await Hive.box(auditLogsBox).put(log.id, log.toMap());
  }
  static List<AuditLog> getAuditLogs() => Hive.box(auditLogsBox).values.map((e) => AuditLog.fromMap(e)).toList().reversed.toList();

  // ===== إجمالي الأصول والتنبيهات =====
  static double getTotalAssets() {
    double cash = getCash();
    double wallets = getWallets().fold(0.0, (sum, w) => sum + w.balance);
    double inventoryValue = getProducts().fold(0.0, (sum, p) => sum + (p.buyPrice * p.qty));
    double machinesValue = getMachines().fold(0.0, (sum, m) => sum + m.balance);
    return cash + wallets + inventoryValue + machinesValue;
  }

  static Map<String, double> getAssetsBreakdown() {
    return {
      'الخزنة (الكاش)': getCash(),
      'المحافظ': getWallets().fold(0.0, (sum, w) => sum + w.balance),
      'المخزون (بسعر الشراء)': getProducts().fold(0.0, (sum, p) => sum + (p.buyPrice * p.qty)),
      'أرصدة المكن': getMachines().fold(0.0, (sum, m) => sum + m.balance),
    };
  }

  static List<Map<String, String>> getAlerts() {
    List<Map<String, String>> alerts = [];
    for (var p in getProducts()) {
      if (p.qty <= 2) alerts.add({'title': 'نقص مخزون', 'message': 'المنتج (${p.name}) متبقي ${p.qty} فقط.', 'type': 'product'});
    }
    for (var w in getWallets()) {
      if (w.limit > 0 && (w.usedLimit / w.limit) >= 0.8) {
        int percent = ((w.usedLimit / w.limit) * 100).toInt();
        alerts.add({'title': 'اقتراب من الليمت', 'message': 'محفظة (${w.name}) استهلكت $percent% من الليمت.', 'type': 'wallet'});
      }
    }
    for (var m in getMachines()) {
      if (m.balance <= 500) alerts.add({'title': 'رصيد مكنة منخفض', 'message': 'مكنة (${m.name}) رصيدها ${m.balance.toInt()} ج. برجاء الشحن.', 'type': 'machine'});
    }
    return alerts;
  }

  static Future<void> closeMonth() async {
    await Hive.box(transactionsBox).clear();
    await Hive.box(expensesBox).clear();
  }
}
