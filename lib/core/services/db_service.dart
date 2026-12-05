import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import '../../data/models/wallet.dart';
import '../../data/models/product.dart';
import '../../data/models/cart_item.dart';
import '../../data/models/debt.dart';
import '../../data/models/net_card.dart';
import '../../data/models/expense.dart';
import '../../data/models/machine.dart'; // 🌟
import '../../data/models/machine_op.dart'; // 🌟

class DbService {
  static const String settingsBox = 'settings';
  static const String walletsBox = 'wallets';
  static const String operationsBox = 'operations';
  static const String productsBox = 'products';
  static const String debtsBox = 'debts';
  static const String netCardsBox = 'net_cards';
  static const String expensesBox = 'expenses';
  static const String machinesBox = 'machines'; // 🌟
  static const String machineOpsBox = 'machine_ops'; // 🌟

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(settingsBox);
    await Hive.openBox(walletsBox);
    await Hive.openBox(operationsBox);
    await Hive.openBox(productsBox);
    await Hive.openBox(debtsBox);
    await Hive.openBox(netCardsBox);
    await Hive.openBox(expensesBox);
    await Hive.openBox(machinesBox); // 🌟
    await Hive.openBox(machineOpsBox); // 🌟
  }

  static String getCurrentMonthKey() => DateFormat('MM-yyyy').format(DateTime.now());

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

  // ===== الديون =====
  static List<Debt> getDebts() => Hive.box(debtsBox).values.map((e) => Debt.fromMap(e)).toList();
  static Future<void> saveDebt(Debt debt) async => await Hive.box(debtsBox).put(debt.id, debt.toMap());
  static Future<void> payDebt(String debtId, double amount, String payMethod) async {
    final box = Hive.box(debtsBox);
    final debtMap = box.get(debtId);
    if (debtMap != null) {
      Debt debt = Debt.fromMap(debtMap);
      debt.paidAmount += amount;
      await saveDebt(debt);
      if (payMethod == 'CASH') {
        await setCash(getCash() + amount);
      } else {
        final wBox = Hive.box(walletsBox);
        final wMap = wBox.get(payMethod);
        if (wMap != null) {
          Wallet w = Wallet.fromMap(wMap);
          w.balance += amount;
          await saveWallet(w);
        }
      }
    }
  }

  // ===== كروت الشبكة =====
  static List<NetCard> getNetCards() => Hive.box(netCardsBox).values.map((e) => NetCard.fromMap(e)).toList();
  static Future<void> saveNetCard(NetCard card) async => await Hive.box(netCardsBox).put(card.id, card.toMap());
  static Future<void> sellNetCard(double price) async {
    await setCash(getCash() + price);
    await addOperation({'type': 'NET_CARD', 'amount': price, 'payMethod': 'CASH', 'date': DateTime.now().toIso8601String()});
  }

  // ===== المصروفات =====
  static List<Expense> getExpenses() => Hive.box(expensesBox).values.map((e) => Expense.fromMap(e)).toList();
  static Future<void> addExpense(Expense expense) async {
    await Hive.box(expensesBox).put(expense.id, expense.toMap());
    await setCash(getCash() - expense.amount);
  }
  static double getTotalExpenses() => getExpenses().fold(0.0, (sum, e) => sum + e.amount);

  // 🌟 ===== المكن (المدفوعات الإلكترونية) =====
  static List<Machine> getMachines() => Hive.box(machinesBox).values.map((e) => Machine.fromMap(e)).toList();
  static Future<void> saveMachine(Machine machine) async => await Hive.box(machinesBox).put(machine.id, machine.toMap());
  static Future<void> deleteMachine(String id) async => await Hive.box(machinesBox).delete(id);
  
  static List<MachineOp> getMachineOps() => Hive.box(machineOpsBox).values.map((e) => MachineOp.fromMap(e)).toList();
  
  // دالة تسجيل عملية سحب/إيداع في المكنة
  static Future<void> addMachineOp(String machineId, String service, double amount, double commission) async {
    final mBox = Hive.box(machinesBox);
    final mMap = mBox.get(machineId);
    if (mMap != null) {
      Machine machine = Machine.fromMap(mMap);
      
      // لو سحب، رصيد المكنة بيقل. لو شحن، بيزيد.
      // هنا بنفترض إنها عملية سحب (العميل سحب كاش من المكنة)
      machine.balance -= amount;
      machine.totalCommission += commission;
      await saveMachine(machine);

      // الفلوس بتزيد في الخزنة (المبلغ اللي اتصرف + العمولة)
      await setCash(getCash() + amount + commission);

      // تسجيل العملية
      final op = MachineOp(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        machineId: machineId,
        service: service,
        amount: amount,
        commission: commission,
        date: DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
      );
      await Hive.box(machineOpsBox).put(op.id, op.toMap());
    }
  }

  // دالة شحن رصيد المكنة
  static Future<void> rechargeMachine(String machineId, double amount, String payMethod) async {
    final mBox = Hive.box(machinesBox);
    final mMap = mBox.get(machineId);
    if (mMap != null) {
      Machine machine = Machine.fromMap(mMap);
      machine.balance += amount;
      await saveMachine(machine);

      if (payMethod == 'CASH') {
        await setCash(getCash() - amount);
      } else {
        final wBox = Hive.box(walletsBox);
        final wMap = wBox.get(payMethod);
        if (wMap != null) {
          Wallet w = Wallet.fromMap(wMap);
          w.balance -= amount;
          await saveWallet(w);
        }
      }
    }
  }

  // إجمالي أرباح المكن
  static double getTotalMachineCommissions() {
    return getMachines().fold(0.0, (sum, m) => sum + m.totalCommission);
  }

  // ===== تسجيل حركة =====
  static Future<void> addOperation(Map<String, dynamic> op) async => await Hive.box(operationsBox).add(op);

  // دالة إتمام البيع
  static Future<void> processSale(List<CartItem> cart, String payMethod) async {
    double total = 0;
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

    if (payMethod == 'CASH') {
      await setCash(getCash() + total);
    } else if (payMethod != 'DEBT') {
      final wBox = Hive.box(walletsBox);
      final wMap = wBox.get(payMethod);
      if (wMap != null) {
        Wallet w = Wallet.fromMap(wMap);
        w.balance += total;
        await saveWallet(w);
      }
    }

    await addOperation({'type': 'SALE', 'amount': total, 'payMethod': payMethod, 'date': DateTime.now().toIso8601String()});
  }
}
