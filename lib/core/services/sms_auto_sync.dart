import 'package:shared_preferences/shared_preferences.dart';
import 'sms_wallet_service.dart';
import '../../data/models/wallet.dart';
import 'db_service.dart';

class SmsAutoSync {
  static const _doneKey = 'sms_sync_done_ids';
  static const _lastWalletKey = 'sms_last_wallet_';

  static Future<Set<String>> _loadDone() async {
    final sp = await SharedPreferences.getInstance();
    return (sp.getStringList(_doneKey) ?? []).toSet();
  }

  static Future<void> _markDone(String id) async {
    final sp = await SharedPreferences.getInstance();
    final list = sp.getStringList(_doneKey) ?? [];
    if (!list.contains(id)) {
      list.add(id);
      if (list.length > 500) list.removeRange(0, list.length - 500);
      await sp.setStringList(_doneKey, list);
    }
  }

  static Future<String?> _getLastWallet(SmsWalletType type) async {
    final sp = await SharedPreferences.getInstance();
    return sp.getString('$_lastWalletKey${type.name}');
  }

  static Future<void> _setLastWallet(
      SmsWalletType type, String walletId) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString('$_lastWalletKey${type.name}', walletId);
  }

  static Future<String> apply(ParsedSms sms) async {
    final done = await _loadDone();
    if (done.contains(sms.opId)) return 'متسجل قبل كده';

    final wallets = DbService.getWallets();
    if (wallets.isEmpty) return 'مفيش محافظ';

    Wallet? target;
    final vfWallets = wallets
        .where((w) =>
            !w.name.contains('انستا') &&
            !w.name.toLowerCase().contains('insta'))
        .toList();
    final ipWallets = wallets
        .where((w) =>
            w.name.contains('انستا') ||
            w.name.toLowerCase().contains('insta') ||
            w.name.toLowerCase().contains('ip'))
        .toList();

    if (sms.type == SmsWalletType.ip) {
      if (ipWallets.isNotEmpty) target = ipWallets.first;
    } else if (sms.type == SmsWalletType.vf) {
      if (sms.isIn && sms.walletPhone.isNotEmpty) {
        for (final w in vfWallets) {
          if (w.name.contains(sms.walletPhone) ||
              w.phone.contains(sms.walletPhone)) {
            target = w;
            break;
          }
        }
      } else if (!sms.isIn) {
        if (sms.walletBalance != null && vfWallets.isNotEmpty) {
          final expectedBefore =
              sms.walletBalance! + sms.amount + sms.fee;
          target = vfWallets.reduce((a, b) =>
              (a.balance - expectedBefore).abs() <
                      (b.balance - expectedBefore).abs()
                  ? a
                  : b);
        }
        if (target == null) {
          final lastId = await _getLastWallet(SmsWalletType.vf);
          if (lastId != null) {
            for (final w in vfWallets) {
              if (w.id == lastId) {
                target = w;
                break;
              }
            }
          }
        }
        if (target == null && vfWallets.isNotEmpty) {
          target = vfWallets.first;
        }
      }
    }

    if (target == null) return 'ملقتش محفظة مناسبة';

    final err = await DbService.processWalletOp(
      target,
      sms.isIn,
      sms.amount,
      sms.fee,
    );

    if (err != null) return err;

    await _markDone(sms.opId);
    await _setLastWallet(sms.type, target.id);
    return 'تم: ${sms.isIn ? 'وارد' : 'صادر'} ${sms.amount} في ${target.name}';
  }
}
