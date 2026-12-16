import 'sms_wallet_service.dart';
import '../../data/models/wallet.dart';
import 'db_service.dart';

class SmsAutoSync {
  static final Set<String> _doneIds = {};

  static Future<String> apply(ParsedSms sms) async {
    if (_doneIds.contains(sms.opId)) return 'متسجل قبل كده';
    _doneIds.add(sms.opId);

    final wallets = DbService.getWallets();
    if (wallets.isEmpty) return 'مفيش محافظ';

    Wallet? target;

    if (sms.type == SmsWalletType.ip) {
      for (final w in wallets) {
        final n = w.name.toLowerCase();
        if (n.contains('ip') || n.contains('انستا') || n.contains('insta')) {
          target = w;
          break;
        }
      }
      target ??= wallets.first;
    }

    if (sms.type == SmsWalletType.vf) {
      for (final w in wallets) {
        if (sms.phone.isNotEmpty && (w.name.contains(sms.phone) || w.phone.contains(sms.phone))) {
          target = w;
          break;
        }
      }
      target ??= wallets.firstWhere(
        (w) => !w.name.toLowerCase().contains('ip') && !w.name.contains('انستا'),
        orElse: () => wallets.first,
      );
    }

    if (target == null) return 'ملقتش محفظة مناسبة';

    final err = await DbService.processWalletOp(
      target,
      sms.isIn,
      sms.amount,
      sms.fee,
    );

    if (err != null) return err;
    return 'تم: ${sms.isIn ? 'وارد' : 'صادر'} ${sms.amount} في ${target.name}';
  }
}
