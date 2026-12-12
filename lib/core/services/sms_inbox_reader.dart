import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import 'package:permission_handler/permission_handler.dart';
import 'sms_wallet_service.dart';
import 'sms_auto_sync.dart';

class SmsInboxReader {
  static Future<String> syncLatest() async {
    final st = await Permission.sms.request();
    if (!st.isGranted) return 'لازم تسمح بقراءة الرسايل';

    final plugin = SmsQuery();
    final messages = await plugin.getAllSms;
    int done = 0;

    for (final m in messages.take(20)) {
      final parsed = SmsWalletService.parse(m.body ?? '', m.sender ?? '');
      if (parsed == null) continue;
      final res = await SmsAutoSync.apply(parsed);
      if (res.startsWith('تم:')) done++;
    }

    if (done == 0) return 'مفيش رسايل جديدة';
    return 'تم تسجيل $done عملية';
  }
}
