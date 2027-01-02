import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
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
  static const String matchesCacheBox = 'matches_cache';
  static const String channelsCacheBox = 'channels_cache';

  static const _pinSalt = 'fazlaka_master_pin_salt_v1';

  static String newId() =>
      '${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(999999)}';

  // ═══════ Init ═══════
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
    await Hive.openBox(matchesCacheBox);
    await Hive.openBox(channelsCacheBox);

    final box = Hive.box(settingsBox);
    if (box.get('app_pin_hash') == null) {
      final oldPin = box.get('app_pin', defaultValue: '1234').toString();
      await box.put('app_pin_hash', _hashPin(oldPin));
      await box.delete('app_pin');
      if (box.get('pin_changed') == null) {
        await box.put('pin_changed', oldPin != '1234');
      }
    }
  }

  // ═══════ PIN ═══════
  static String _hashPin(String pin) {
    final bytes = utf8.encode('$_pinSalt|$pin');
    return sha256.convert(bytes).toString();
  }

  static Future<bool> verifyPin(String pin) async {
    final box = Hive.box(settingsBox);
    final stored = box.get('app_pin_hash')?.toString();
    if (stored == null) {
      final old = box.get('app_pin', defaultValue: '1234').toString();
      if (old == pin) {
        await box.put('app_pin_hash', _hashPin(pin));
        await box.delete('app_pin');
        return true;
      }
      return false;
    }
    return stored == _hashPin(pin);
  }

  static Future<void> setAppPin(String pin) async {
    await Hive.box(settingsBox).put('app_pin_hash', _hashPin(pin));
    await Hive.box(settingsBox).put('pin_changed', true);
  }

  static bool isDefaultPinChanged() =>
      Hive.box(settingsBox).get('pin_changed', defaultValue: false);

  static Future<void> setDefaultPinChanged(bool changed) async =>
      await Hive.box(settingsBox).put('pin_changed', changed);

  // ═══════ Owner Email ═══════
  static String getOwnerEmail() =>
      Hive.box(settingsBox).get('owner_email', defaultValue: '') as String;

  static Future<void> setOwnerEmail(String email) async =>
      await Hive.box(settingsBox).put('owner_email', email);

  static Future<void> clearOwnerEmail() async =>
      await Hive.box(settingsBox).delete('owner_email');

  // ═══════ Month / Cash ═══════
  static String getCurrentMonthKey() =>
      DateFormat('MM-yyyy').format(DateTime.now());

  static double _toDouble(dynamic v, [double fallback = 0.0]) =>
      v is num ? v.toDouble() : (double.tryParse('${v ?? ''}') ?? fallback);

  static double getCash() =>
      _toDouble(Hive.box(settingsBox).get('cash', defaultValue: 0.0));

  static Future<void> setCash(double amount) async =>
      await Hive.box(settingsBox).put('cash', amount);

  static Future<void> adjustCash({
    required double newAmount,
    String? reason,
  }) async {
    final old = getCash();
    await setCash(newAmount);
    await addAuditLog(
      'تعديل رصيد الخزنة',
      'تم تعديل الخزنة من ${old.toStringAsFixed(0)} إلى ${newAmount.toStringAsFixed(0)}'
          '${reason != null && reason.isNotEmpty ? ' - السبب: $reason' : ''}',
    );
  }

  static bool isAppLocked() =>
      Hive.box(settingsBox).get('is_locked', defaultValue: true);

  static Future<void> setAppLocked(bool locked) async =>
      await Hive.box(settingsBox).put('is_locked', locked);

  static String _norm(String s) => s
      .toLowerCase()
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .trim();

  static bool _match(String value, String q) =>
      q.trim().isEmpty ? true : _norm(value).contains(_norm(q));

  // ═══════ Wallets ═══════
  static List<Wallet> getWallets() {
    final box = Hive.box(walletsBox);
    final list = box.values.map((e) => Wallet.fromMap(e)).toList();
    final currentMonth = getCurrentMonthKey();
    for (int i = 0; i < list.length; i++) {
      final w = list[i];
      if (w.monthKey != currentMonth) {
        w.usedLimit = 0;
        w.monthKey = currentMonth;
        box.put(w.id, w.toMap());
      }
    }
    final orderStr =
        Hive.box(settingsBox).get('wallet_order', defaultValue: '') as String;
    if (orderStr.isEmpty) {
      list.sort((a, b) => _norm(a.name).compareTo(_norm(b.name)));
      return list;
    }
    final order = orderStr.split(',');
    list.sort((a, b) {
      final ia = order.indexOf(a.id);
      final ib = order.indexOf(b.id);
      if (ia == -1 && ib == -1) return _norm(a.name).compareTo(_norm(b.name));
      if (ia == -1) return 1;
      if (ib == -1) return -1;
      return ia.compareTo(ib);
    });
    return list;
  }

  static Future<void> saveWalletsOrder(List<String> ids) async =>
      await Hive.box(settingsBox).put('wallet_order', ids.join(','));

  static Future<void> saveWallet(Wallet wallet) async =>
      await Hive.box(walletsBox).put(wallet.id, wallet.toMap());

  static Future<void> deleteWallet(String id) async =>
      await Hive.box(walletsBox).delete(id);

  static List<Wallet> searchWallets(String q) {
    if (q.trim().isEmpty) return getWallets();
    return getWallets()
        .where((w) =>
            _match(w.name, q) || _match(w.phone, q) || _match(w.type, q))
        .toList();
  }

  // ═══════ Wallet Operation ═══════
  static Future<String?> processWalletOp(
    Wallet wallet,
    bool isIn,
    double amount,
    double fee,
  ) async {
    if (amount <= 0) return 'المبلغ لازم يكون أكبر من صفر';
    if (fee < 0) return 'العمولة مش ممكن تكون بالسالب';

    if (!isIn) {
      // WALLET_OUT (صادر): العميل يحوّل من محفظتك، يدفع (amount + fee) كاش
      if (amount > wallet.balance) return 'رصيد المحفظة لا يكفي';
      if (amount > wallet.remainingLimit) return 'تجاوزت الليمت الشهري';
      wallet.balance -= amount;
      wallet.usedLimit += amount;
      await setCash(getCash() + amount + fee);
    } else {
      // WALLET_IN (وارد): العميل يحوّل لمحفظتك، تعطيه (amount - fee) كاش
      wallet.balance += amount;
      await setCash(getCash() - (amount - fee));
    }

    await saveWallet(wallet);
    final t = Transaction(
      id: newId(),
      type: isIn ? 'WALLET_IN' : 'WALLET_OUT',
      amount: amount,
      profit: fee,
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
      method: 'WALLET',
      referenceId: wallet.id,
    );
    await Hive.box(transactionsBox).put(t.id, t.toMap());
    return null;
  }

  static Future<String?> updateWalletOp(
    String opId,
    String walletId,
    bool isIn,
    double oldAmount,
    double oldFee,
    double newAmount,
    double newFee,
  ) async {
    if (newAmount <= 0) return 'المبلغ الجديد لازم يكون أكبر من صفر';
    if (newFee < 0) return 'العمولة مش ممكن تكون بالسالب';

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
      double remainingAfterRevert =
          wallet.limit > 0 ? (wallet.limit - projectedUsedLimit) : 999999999;
      if (newAmount > projectedBalance) {
        return 'رصيد المحفظة لا يكفي للتعديل';
      }
      if (wallet.limit > 0 && newAmount > remainingAfterRevert) {
        return 'تجاوزت الليمت الشهري للتعديل';
      }
    }

    if (isIn) {
      projectedBalance += newAmount;
      projectedCash -= (newAmount - newFee);
    } else {
      projectedBalance -= newAmount;
      projectedUsedLimit += newAmount;
      projectedCash += (newAmount + newFee);
    }

    if (projectedBalance < 0) return 'رصيد المحفظة لا يكفي للتعديل';

    wallet.balance = projectedBalance;
    wallet.usedLimit = projectedUsedLimit;
    await saveWallet(wallet);
    await setCash(projectedCash);

    final tBox = Hive.box(transactionsBox);
    final oldOpMap = tBox.get(opId);
    if (oldOpMap != null) {
      Transaction oldOp = Transaction.fromMap(oldOpMap);
      Transaction newOp = Transaction(
        id: oldOp.id,
        type: oldOp.type,
        amount: newAmount,
        profit: newFee,
        date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
        method: oldOp.method,
        referenceId: oldOp.referenceId,
        note: oldOp.note,
      );
      await tBox.put(opId, newOp.toMap());
    }

    await addAuditLog('تعديل حركة محفظة',
        'تم تعديل حركة ${isIn ? "وارد" : "صادر"} من $oldAmount إلى $newAmount');
    return null;
  }

  static Future<void> deleteWalletOp(
    String opId,
    String walletId,
    bool isIn,
    double amount,
    double fee,
  ) async {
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
      await addAuditLog('حذف حركة محفظة',
          'تم حذف حركة ${isIn ? "وارد" : "صادر"} بمبلغ $amount');
    }
  }

  // ═══════ Products ═══════
  static List<Product> getProducts() {
    final list =
        Hive.box(productsBox).values.map((e) => Product.fromMap(e)).toList();
    list.sort((a, b) => _norm(a.name).compareTo(_norm(b.name)));
    return list;
  }

  static Future<void> saveProduct(Product product) async =>
      await Hive.box(productsBox).put(product.id, product.toMap());

  static Future<void> deleteProduct(String id) async {
    await Hive.box(productsBox).delete(id);
    await addAuditLog('حذف منتج', 'تم حذف منتج برقم $id');
  }

  static List<Product> searchProducts(String q) => q.trim().isEmpty
      ? getProducts()
      : getProducts()
          .where((p) => _match(p.name, q) || _match(p.barcode, q))
          .toList();

  // ═══════ Sales ═══════
  static Future<String?> processSale(
    Map<String, int> cart,
    String payMethod,
    double total,
    double profit, {
    String? walletId,
    String? customerId,
    double discount = 0,
    Map<String, List<String>>? soldSerials,
  }) async {
    if (cart.isEmpty) return 'السلة فاضية';
    if (total <= 0) return 'الإجمالي لازم يكون أكبر من صفر';

    final pBox = Hive.box(productsBox);
    for (var entry in cart.entries) {
      final pMap = pBox.get(entry.key);
      if (pMap == null) return 'المنتج غير موجود';
      Product p = Product.fromMap(pMap);
      if (entry.value <= 0) return 'كمية غير صحيحة للمنتج (${p.name})';
      if (!p.trackSerial && entry.value > p.qty) {
        return 'الكمية المطلوبة من (${p.name}) غير متوفرة، المتاح: ${p.qty}';
      }
      if (p.trackSerial) {
        final chosen = soldSerials?[p.id] ?? [];
        if (chosen.length != entry.value) {
          return 'اختر السيريالات المطلوبة للمنتج (${p.name})';
        }
      }
    }

    if (payMethod == 'محفظة') {
      if (walletId == null) return 'اختر المحفظة';
      if (Hive.box(walletsBox).get(walletId) == null) return 'المحفظة غير موجودة';
    }
    if (payMethod == 'أجل') {
      if (customerId == null) return 'اختر العميل';
      if (Hive.box(customersBox).get(customerId) == null) return 'العميل غير موجود';
    }

    for (var entry in cart.entries) {
      final pMap = pBox.get(entry.key);
      if (pMap != null) {
        Product p = Product.fromMap(pMap);
        if (p.trackSerial) {
          final chosen = soldSerials?[p.id] ?? [];
          p.serials.removeWhere((s) => chosen.contains(s));
          p.qty -= chosen.length;
        } else {
          p.qty -= entry.value;
        }
        await saveProduct(p);
      }
    }

    if (payMethod == 'كاش') {
      await setCash(getCash() + total);
    } else if (payMethod == 'محفظة' && walletId != null) {
      final wMap = Hive.box(walletsBox).get(walletId);
      if (wMap != null) {
        Wallet w = Wallet.fromMap(wMap);
        w.balance += total;
        await saveWallet(w);
      }
    } else if (payMethod == 'أجل' && customerId != null) {
      final cMap = Hive.box(customersBox).get(customerId);
      if (cMap != null) {
        Customer c = Customer.fromMap(cMap);
        c.totalDebt += total;
        await saveCustomer(c);
      }
    }

    final t = Transaction(
      id: newId(),
      type: 'SALE',
      amount: total,
      profit: profit - discount,
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
      method: payMethod == 'محفظة'
          ? 'WALLET'
          : (payMethod == 'أجل' ? 'CUSTOMER' : 'CASH'),
      referenceId: payMethod == 'محفظة'
          ? (walletId ?? 'POS')
          : (payMethod == 'أجل' ? (customerId ?? 'POS') : 'POS'),
    );
    await Hive.box(transactionsBox).put(t.id, t.toMap());
    return null;
  }

  // ═══════ Returns ═══════
  static Future<String?> processReturn(
    String productId,
    int qty,
    double total,
    String payMethod, {
    String? walletId,
    String? customerId,
    List<String>? serials,
  }) async {
    if (qty <= 0) return 'الكمية لازم تكون أكبر من صفر';
    if (total < 0) return 'المبلغ غير صحيح';

    final pBox = Hive.box(productsBox);
    final pMap = pBox.get(productId);
    if (pMap == null) return 'المنتج غير موجود';

    Product p = Product.fromMap(pMap);
    if (p.trackSerial) {
      if (serials == null || serials.isEmpty) return 'اختر السيريالات المرتجعة';
      for (final s in serials) {
        if (!p.serials.contains(s)) p.serials.add(s);
      }
      p.qty += serials.length;
    } else {
      p.qty += qty;
    }
    await saveProduct(p);

    if (payMethod == 'كاش') {
      if (total > getCash()) return 'الخزنة لا تكفي لإرجاع المبلغ';
      await setCash(getCash() - total);
    } else if (payMethod == 'محفظة' && walletId != null) {
      final wMap = Hive.box(walletsBox).get(walletId);
      if (wMap != null) {
        Wallet w = Wallet.fromMap(wMap);
        if (total > w.balance) return 'رصيد المحفظة لا يكفي';
        w.balance -= total;
        await saveWallet(w);
      }
    } else if (payMethod == 'أجل' && customerId != null) {
      final cMap = Hive.box(customersBox).get(customerId);
      if (cMap != null) {
        Customer c = Customer.fromMap(cMap);
        c.totalDebt -= total;
        if (c.totalDebt < 0) c.totalDebt = 0;
        await saveCustomer(c);
      }
    }

    final t = Transaction(
      id: newId(),
      type: 'RETURN',
      amount: total,
      profit: -((p.sellPrice - p.buyPrice) * qty),
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
      method: payMethod == 'محفظة'
          ? 'WALLET'
          : (payMethod == 'أجل' ? 'CUSTOMER' : 'CASH'),
      referenceId: 'RETURN',
    );
    await Hive.box(transactionsBox).put(t.id, t.toMap());
    await addAuditLog('مرتجع', 'تم إرجاع $qty من ${p.name} بمبلغ $total');
    return null;
  }

  // ═══════ Customers ═══════
  static List<Customer> getCustomers() {
    final list =
        Hive.box(customersBox).values.map((e) => Customer.fromMap(e)).toList();
    list.sort((a, b) => _norm(a.name).compareTo(_norm(b.name)));
    return list;
  }

  static Future<void> saveCustomer(Customer customer) async =>
      await Hive.box(customersBox).put(customer.id, customer.toMap());

  static List<Customer> searchCustomers(String q) => q.trim().isEmpty
      ? getCustomers()
      : getCustomers().where((c) => _match(c.name, q)).toList();

  static Future<String?> addCustomerDebt(
    Customer customer,
    double amount,
    String note,
  ) async {
    if (amount <= 0) return 'المبلغ لازم يكون أكبر من صفر';
    customer.totalDebt += amount;
    await saveCustomer(customer);
    final t = Transaction(
      id: newId(),
      type: 'DEBT_ADD',
      amount: amount,
      profit: 0,
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
      method: 'CUSTOMER',
      referenceId: customer.id,
      note: note,
    );
    await Hive.box(transactionsBox).put(t.id, t.toMap());
    return null;
  }

  static Future<String?> payCustomerDebt(
    String customerId,
    double amount,
  ) async {
    if (amount <= 0) return 'المبلغ لازم يكون أكبر من صفر';
    final box = Hive.box(customersBox);
    final map = box.get(customerId);
    if (map == null) return 'العميل غير موجود';
    Customer c = Customer.fromMap(map);
    if (amount > c.remaining) return 'المبلغ أكبر من الدين المتبقي';
    c.paidAmount += amount;
    await saveCustomer(c);
    await setCash(getCash() + amount);
    final t = Transaction(
      id: newId(),
      type: 'DEBT_PAY',
      amount: amount,
      profit: 0,
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
      method: 'CUSTOMER',
      referenceId: customerId,
    );
    await Hive.box(transactionsBox).put(t.id, t.toMap());
    return null;
  }

  // ═══════ Expenses ═══════
  static List<Expense> getExpenses() =>
      Hive.box(expensesBox).values.map((e) => Expense.fromMap(e)).toList();

  static Future<String?> addExpense(Expense expense) async {
    if (expense.amount <= 0) return 'المبلغ لازم يكون أكبر من صفر';

    if (expense.paymentMethod == 'WALLET') {
      if (expense.walletId == null) return 'اختر المحفظة';
      final wMap = Hive.box(walletsBox).get(expense.walletId);
      if (wMap == null) return 'المحفظة غير موجودة';
      Wallet w = Wallet.fromMap(wMap);
      if (expense.amount > w.balance) return 'رصيد المحفظة لا يكفي';
      w.balance -= expense.amount;
      await saveWallet(w);
    } else {
      if (expense.amount > getCash()) return 'الخزنة لا تكفي';
      await setCash(getCash() - expense.amount);
    }

    await Hive.box(expensesBox).put(expense.id, expense.toMap());

    final t = Transaction(
      id: newId(),
      type: 'EXPENSE',
      amount: expense.amount,
      profit: 0,
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
      method: expense.paymentMethod,
      referenceId: expense.id,
    );
    await Hive.box(transactionsBox).put(t.id, t.toMap());
    return null;
  }

  static Future<String?> updateExpense(Expense expense) async {
    if (expense.amount <= 0) return 'المبلغ لازم يكون أكبر من صفر';
    final box = Hive.box(expensesBox);
    final oldMap = box.get(expense.id);
    if (oldMap == null) return 'المصروف غير موجود';
    final old = Expense.fromMap(oldMap);

    double cashDelta = 0;
    final Map<String, double> walletDeltas = {};

    // Revert old
    if (old.paymentMethod == 'WALLET' && old.walletId != null) {
      walletDeltas[old.walletId!] =
          (walletDeltas[old.walletId!] ?? 0) + old.amount;
    } else {
      cashDelta += old.amount;
    }

    // Apply new
    if (expense.paymentMethod == 'WALLET') {
      if (expense.walletId == null) return 'اختر المحفظة';
      final wMap = Hive.box(walletsBox).get(expense.walletId);
      if (wMap == null) return 'المحفظة غير موجودة';
      walletDeltas[expense.walletId!] =
          (walletDeltas[expense.walletId!] ?? 0) - expense.amount;
    } else {
      cashDelta -= expense.amount;
    }

    // Validate
    if (getCash() + cashDelta < 0) return 'الخزنة لا تكفي';
    for (final entry in walletDeltas.entries) {
      final wMap = Hive.box(walletsBox).get(entry.key);
      if (wMap == null) return 'المحفظة غير موجودة';
      Wallet w = Wallet.fromMap(wMap);
      if (w.balance + entry.value < 0) return 'رصيد المحفظة لا يكفي';
    }

    // Apply
    await setCash(getCash() + cashDelta);
    for (final entry in walletDeltas.entries) {
      final wMap = Hive.box(walletsBox).get(entry.key);
      if (wMap != null) {
        Wallet w = Wallet.fromMap(wMap);
        w.balance += entry.value;
        await saveWallet(w);
      }
    }

    await box.put(expense.id, expense.toMap());

    // Update transaction
    final tBox = Hive.box(transactionsBox);
    final keysToDelete = <dynamic>[];
    for (final k in tBox.keys) {
      final m = tBox.get(k);
      if (m != null &&
          m['type'] == 'EXPENSE' &&
          m['referenceId'] == expense.id) {
        keysToDelete.add(k);
      }
    }
    for (final k in keysToDelete) {
      await tBox.delete(k);
    }
    final t = Transaction(
      id: newId(),
      type: 'EXPENSE',
      amount: expense.amount,
      profit: 0,
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
      method: expense.paymentMethod,
      referenceId: expense.id,
    );
    await tBox.put(t.id, t.toMap());

    await addAuditLog('تعديل مصروف',
        'تم تعديل ${expense.title}: من ${old.amount} إلى ${expense.amount}');
    return null;
  }

  static Future<void> deleteExpense(String id) async {
    final box = Hive.box(expensesBox);
    final map = box.get(id);
    if (map != null) {
      final old = Expense.fromMap(map);
      if (old.paymentMethod == 'WALLET' && old.walletId != null) {
        final wMap = Hive.box(walletsBox).get(old.walletId);
        if (wMap != null) {
          Wallet w = Wallet.fromMap(wMap);
          w.balance += old.amount;
          await saveWallet(w);
        }
      } else {
        await setCash(getCash() + old.amount);
      }
      await box.delete(id);
      await addAuditLog('حذف مصروف', 'تم حذف ${old.title} بمبلغ ${old.amount}');
    }
  }

  static double getTotalExpenses() =>
      getExpenses().fold(0.0, (sum, e) => sum + e.amount);

  static List<Expense> searchExpenses(String q) => q.trim().isEmpty
      ? getExpenses()
      : getExpenses().where((e) => _match(e.title, q)).toList();

  // ═══════ Machines ═══════
  static List<Machine> getMachines() {
    final list =
        Hive.box(machinesBox).values.map((e) => Machine.fromMap(e)).toList();
    list.sort((a, b) => _norm(a.name).compareTo(_norm(b.name)));
    return list;
  }

  static Future<void> saveMachine(Machine machine) async =>
      await Hive.box(machinesBox).put(machine.id, machine.toMap());

  static List<Machine> searchMachines(String q) => q.trim().isEmpty
      ? getMachines()
      : getMachines().where((m) => _match(m.name, q)).toList();

  static List<MachineOp> getMachineOps() =>
      Hive.box(machineOpsBox).values.map((e) => MachineOp.fromMap(e)).toList();

  static List<MachineOp> searchMachineOps(String q) => q.trim().isEmpty
      ? getMachineOps()
      : getMachineOps()
          .where((o) => _match(o.service, q) || _match(o.machineId, q))
          .toList();

  static Future<String?> addMachineOp(
    String machineId,
    String service,
    String number,
    double grossAmount,
    double commission,
    String paymentMethod,
    String? walletId,
    String? customerId,
  ) async {
    if (grossAmount <= 0) return 'المبلغ لازم يكون أكبر من صفر';
    if (commission < 0) return 'العمولة مش ممكن تكون بالسالب';

    final mBox = Hive.box(machinesBox);
    final mMap = mBox.get(machineId);
    if (mMap == null) return 'الماكينة غير موجودة';

    Machine machine = Machine.fromMap(mMap);
    if (grossAmount > machine.balance) return 'رصيد الماكينة لا يكفي';

    if (paymentMethod == 'محفظة' && walletId == null) return 'اختر المحفظة';
    if (paymentMethod == 'أجل' && customerId == null) return 'اختر العميل';

    machine.balance -= grossAmount;
    machine.totalCommission += commission;
    await saveMachine(machine);

    double totalCollected = grossAmount + commission;

    if (paymentMethod == 'كاش') {
      await setCash(getCash() + totalCollected);
    } else if (paymentMethod == 'محفظة' && walletId != null) {
      final wMap = Hive.box(walletsBox).get(walletId);
      if (wMap == null) return 'المحفظة غير موجودة';
      Wallet w = Wallet.fromMap(wMap);
      w.balance += totalCollected;
      await saveWallet(w);
    } else if (paymentMethod == 'أجل' && customerId != null) {
      final cMap = Hive.box(customersBox).get(customerId);
      if (cMap == null) return 'العميل غير موجود';
      Customer c = Customer.fromMap(cMap);
      c.totalDebt += totalCollected;
      await saveCustomer(c);
    }

    final op = MachineOp(
      id: newId(),
      machineId: machineId,
      service: service,
      number: number,
      amount: grossAmount,
      commission: commission,
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
    );
    await Hive.box(machineOpsBox).put(op.id, op.toMap());

    final t = Transaction(
      id: newId(),
      type: 'MACHINE',
      amount: totalCollected,
      profit: commission,
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
      method: paymentMethod,
      referenceId: machineId,
    );
    await Hive.box(transactionsBox).put(t.id, t.toMap());

    await addAuditLog('عملية مكنة',
        'تم تنفيذ $service بمبلغ $grossAmount وعمولة $commission');
    return null;
  }

  static Future<String?> rechargeMachine(
    String machineId,
    double amount, {
    String paymentMethod = 'كاش',
    String? walletId,
  }) async {
    if (amount <= 0) return 'المبلغ لازم يكون أكبر من صفر';

    if (paymentMethod == 'محفظة') {
      if (walletId == null) return 'اختر المحفظة';
      final wBox = Hive.box(walletsBox);
      final wMap = wBox.get(walletId);
      if (wMap == null) return 'المحفظة غير موجودة';
      Wallet w = Wallet.fromMap(wMap);
      if (amount > w.balance) return 'رصيد المحفظة لا يكفي';
      w.balance -= amount;
      await saveWallet(w);
    } else {
      if (amount > getCash()) return 'الخزنة لا تكفي';
      await setCash(getCash() - amount);
    }

    final mBox = Hive.box(machinesBox);
    final mMap = mBox.get(machineId);
    if (mMap == null) return 'الماكينة غير موجودة';
    Machine machine = Machine.fromMap(mMap);
    machine.balance += amount;
    await saveMachine(machine);

    await addAuditLog(
      'شحن مكنة',
      'تم شحن ${machine.name} بمبلغ $amount من ${paymentMethod == 'محفظة' ? 'المحفظة' : 'الخزنة'}',
    );
    return null;
  }

  // ═══════ Net Cards ═══════
  static List<NetCard> getNetCards() =>
      Hive.box(netCardsBox).values.map((e) => NetCard.fromMap(e)).toList();

  static Future<void> saveNetCard(NetCard card) async =>
      await Hive.box(netCardsBox).put(card.id, card.toMap());

  static List<NetCard> searchNetCards(String q) => q.trim().isEmpty
      ? getNetCards()
      : getNetCards()
          .where((c) => _match(c.username, q) || _match(c.profile, q))
          .toList();

  static Future<String?> sellNetCard(double price, {double cost = 0}) async {
    if (price <= 0) return 'السعر لازم يكون أكبر من صفر';
    if (cost < 0) return 'التكلفة مش ممكن تكون بالسالب';
    if (cost > price) return 'التكلفة أكبر من السعر';

    await setCash(getCash() + price);

    if (cost > 0) {
      await setCash(getCash() - cost);
      final expense = Expense(
        id: newId(),
        title: 'تكلفة كروت شبكة',
        amount: cost,
        date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
        paymentMethod: 'CASH',
      );
      await Hive.box(expensesBox).put(expense.id, expense.toMap());
    }

    final t = Transaction(
      id: newId(),
      type: 'NET_CARD',
      amount: price,
      profit: price,
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
      method: 'CASH',
      referenceId: 'NET_CARD',
    );
    await Hive.box(transactionsBox).put(t.id, t.toMap());

    if (cost > 0) {
      await addAuditLog(
        'بيع كارت شبكة',
        'بمبلغ $price، التكلفة $cost، الربح الصافي ${price - cost}',
      );
    }
    return null;
  }

  static Future<String?> renewNetCard({
    required String cardName,
    required double price,
    required String paymentMethod,
    String? walletId,
    String? customerId,
    double cost = 0,
  }) async {
    if (price <= 0) return 'السعر لازم يكون أكبر من صفر';
    if (cost < 0) return 'التكلفة مش ممكن تكون بالسالب';
    if (cost > price) return 'التكلفة أكبر من السعر';

    if (paymentMethod == 'محفظة') {
      if (walletId == null) return 'اختر المحفظة';
      final wBox = Hive.box(walletsBox);
      final wMap = wBox.get(walletId);
      if (wMap == null) return 'المحفظة غير موجودة';
      Wallet w = Wallet.fromMap(wMap);
      w.balance += price;
      await saveWallet(w);
    } else if (paymentMethod == 'أجل') {
      if (customerId == null) return 'اختر العميل';
      final cBox = Hive.box(customersBox);
      final cMap = cBox.get(customerId);
      if (cMap == null) return 'العميل غير موجود';
      Customer c = Customer.fromMap(cMap);
      c.totalDebt += price;
      await saveCustomer(c);
    } else {
      await setCash(getCash() + price);
    }

    if (cost > 0) {
      await setCash(getCash() - cost);
      final expense = Expense(
        id: newId(),
        title: 'تجديد كارت شبكة',
        amount: cost,
        date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
        paymentMethod: 'CASH',
      );
      await Hive.box(expensesBox).put(expense.id, expense.toMap());
    }

    final t = Transaction(
      id: newId(),
      type: 'NET_CARD_RENEW',
      amount: price,
      profit: price,
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
      method: paymentMethod == 'محفظة'
          ? 'WALLET'
          : (paymentMethod == 'أجل' ? 'CUSTOMER' : 'CASH'),
      referenceId: cardName,
    );
    await Hive.box(transactionsBox).put(t.id, t.toMap());

    await addAuditLog(
      'تجديد كارت',
      'تم تجديد كارت $cardName بمبلغ $price، تكلفة $cost',
    );
    return null;
  }

  // ═══════ Audit Log ═══════
  static Future<void> addAuditLog(String action, String details) async {
    final log = AuditLog(
      id: newId(),
      action: action,
      details: details,
      date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
    );
    await Hive.box(auditLogsBox).put(log.id, log.toMap());
  }

  static List<AuditLog> getAuditLogs() => Hive.box(auditLogsBox)
      .values
      .map((e) => AuditLog.fromMap(e))
      .toList()
      .reversed
      .toList();

  // ═══════ Assets & Alerts ═══════
  static double getDebtsTotal() => getCustomers()
      .fold(0.0, (sum, c) => sum + (c.remaining > 0 ? c.remaining : 0.0));

  static double getTotalAssets() {
    return getCash() +
        getWallets().fold(0.0, (sum, w) => sum + w.balance) +
        getProducts().fold(0.0, (sum, p) => sum + (p.buyPrice * p.qty)) +
        getMachines().fold(0.0, (sum, m) => sum + m.balance) +
        getDebtsTotal();
  }

  static Map<String, double> getAssetsBreakdown() => {
        'cash': getCash(),
        'wallets': getWallets().fold(0.0, (sum, w) => sum + w.balance),
        'inventory':
            getProducts().fold(0.0, (sum, p) => sum + (p.buyPrice * p.qty)),
        'machines': getMachines().fold(0.0, (sum, m) => sum + m.balance),
        'debts': getDebtsTotal(),
      };

  static List<Map<String, String>> getAlerts() {
    List<Map<String, String>> alerts = [];
    for (var p in getProducts()) {
      if (p.qty <= 2) {
        alerts.add({
          'title': 'نقص مخزون',
          'titleEn': 'Low Stock',
          'message': 'المنتج (${p.name}) متبقي ${p.qty} فقط',
          'messageEn': 'Product (${p.name}) only ${p.qty} left',
          'type': 'product',
        });
      }
    }
    for (var w in getWallets()) {
      if (w.limit > 0 && (w.usedLimit / w.limit) >= 0.8) {
        int percent = ((w.usedLimit / w.limit) * 100).toInt();
        alerts.add({
          'title': 'اقتراب من الليمت',
          'titleEn': 'Limit Approaching',
          'message': 'محفظة (${w.name}) استهلكت $percent% من الليمت',
          'messageEn': 'Wallet (${w.name}) used $percent% of the limit',
          'type': 'wallet',
        });
      }
    }
    for (var m in getMachines()) {
      if (m.balance <= 500) {
        alerts.add({
          'title': 'رصيد مكنة منخفض',
          'titleEn': 'Low Machine Balance',
          'message': 'مكنة (${m.name}) رصيدها ${m.balance.toInt()} ج، برجاء الشحن',
          'messageEn': 'Machine (${m.name}) balance is ${m.balance.toInt()} EGP',
          'type': 'machine',
        });
      }
    }
    for (var c in getCustomers()) {
      if (c.remaining >= 1000) {
        alerts.add({
          'title': 'دين كبير',
          'titleEn': 'Large Debt',
          'message': 'العميل (${c.name}) عليه ${c.remaining.toInt()} ج',
          'messageEn': 'Customer (${c.name}) owes ${c.remaining.toInt()} EGP',
          'type': 'debt',
        });
      }
      if (c.remaining > 0 && c.date.isNotEmpty) {
        try {
          final debtDate = DateTime.parse(c.date);
          final daysOld = DateTime.now().difference(debtDate).inDays;
          if (daysOld >= 30) {
            alerts.add({
              'title': 'دين قديم',
              'titleEn': 'Old Debt',
              'message':
                  'العميل (${c.name}) عليه ${c.remaining.toInt()} ج من $daysOld يوم',
              'messageEn':
                  'Customer (${c.name}) owes ${c.remaining.toInt()} EGP for $daysOld days',
              'type': 'debt',
            });
          }
        } catch (_) {}
      }
    }
    return alerts;
  }

  // ═══════ Cache ═══════
  static Future<void> clearMatchesCache() async {
    await Hive.box(matchesCacheBox).clear();
    await Hive.box(channelsCacheBox).clear();
  }

  static int getMatchesCacheCount() => Hive.box(matchesCacheBox).length;

  static Future<void> clearOldMatchesCache() async {
    final box = Hive.box(matchesCacheBox);
    final now = DateTime.now();
    final keysToDelete = <dynamic>[];
    for (final k in box.keys) {
      final keyStr = k.toString();
      final parts = keyStr.split('_');
      if (parts.length >= 3) {
        final ymd = parts.last;
        if (ymd.length == 8) {
          try {
            final date = DateTime(
              int.parse(ymd.substring(0, 4)),
              int.parse(ymd.substring(4, 6)),
              int.parse(ymd.substring(6, 8)),
            );
            if (now.difference(date).inDays > 7) {
              keysToDelete.add(k);
            }
          } catch (_) {}
        }
      }
    }
    for (final k in keysToDelete) {
      await box.delete(k);
    }
  }

  // ═══════ Close Day ═══════
  static Future<void> closeDay() async {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

    final tBox = Hive.box(transactionsBox);
    final tKeys = <dynamic>[];
    for (final k in tBox.keys) {
      final m = tBox.get(k);
      if (m != null && (m['date'] ?? '').toString().startsWith(today)) {
        tKeys.add(k);
      }
    }
    for (final k in tKeys) {
      await tBox.delete(k);
    }

    final eBox = Hive.box(expensesBox);
    final eKeys = <dynamic>[];
    for (final k in eBox.keys) {
      final m = eBox.get(k);
      if (m != null && (m['date'] ?? '').toString().startsWith(today)) {
        eKeys.add(k);
      }
    }
    for (final k in eKeys) {
      await eBox.delete(k);
    }

    final mBox = Hive.box(machineOpsBox);
    final mKeys = <dynamic>[];
    for (final k in mBox.keys) {
      final m = mBox.get(k);
      if (m != null && (m['date'] ?? '').toString().startsWith(today)) {
        mKeys.add(k);
      }
    }
    for (final k in mKeys) {
      await mBox.delete(k);
    }

    await addAuditLog('تقفيل اليوم', 'تم تقفيل يوم $today وبدء يوم جديد');
  }

  // ═══════ Close Month ═══════
  static Future<void> closeMonth() async {
    await Hive.box(transactionsBox).clear();
    await Hive.box(expensesBox).clear();
    await Hive.box(machineOpsBox).clear();
    final wBox = Hive.box(walletsBox);
    for (final key in wBox.keys) {
      final m = wBox.get(key);
      if (m != null) {
        final w = Wallet.fromMap(m);
        w.usedLimit = 0;
        w.monthKey = getCurrentMonthKey();
        await wBox.put(key, w.toMap());
      }
    }
    await addAuditLog('تقفيل الشهر', 'تم تقفيل الشهر وبدء شهر جديد');
  }
}
