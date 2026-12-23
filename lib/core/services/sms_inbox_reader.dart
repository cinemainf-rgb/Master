import 'package:flutter/services.dart';
import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import 'package:permission_handler/permission_handler.dart';
import 'sms_wallet_service.dart';
import 'sms_auto_sync.dart';

class SmsInboxReader {
  static const MethodChannel _bgChannel =
      MethodChannel('com.fazlaka.master/sms_background');

  static Future<List<Map<String, String>>> _getPendingSms() async {
    try {
      final res = await _bgChannel.invokeMethod('getPendingSms');
      if (res == null) return [];
      final list = (res as List).cast<Map>();
      return list
          .map((e) => {
                'sender': '${e['sender'] ?? ''}',
                'body': '${e['body'] ?? ''}',
              })
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _clearPendingSms() async {
    try {
      await _bgChannel.invokeMethod('clearPendingSms');
    } catch (_) {}
  }

  /// مزامنة صامتة (بدون طلب صلاحيات أو رسائل). تُستخدم عند فتح التطبيق.
  static Future<void> syncSilently() async {
    final status = await Permission.sms.status;
    if (!status.isGranted) return;
    try {
      await syncLatest();
    } catch (_) {}
  }

  static Future<String> syncLatest() async {
    final status = await Permission.sms.status;

    if (status.isPermanentlyDenied) {
      return 'صلاحية الرسايل مقفولة من إعدادات الموبايل. افتح الإعدادات وفعّلها.';
    }

    if (!status.isGranted) {
      final requested = await Permission.sms.request();
      if (!requested.isGranted) {
        return 'لازم تسمح بقراءة الرسايل عشان نقدر نزامن المحافظ.';
      }
    }

    try {
      int done = 0;

      final pending = await _getPendingSms();
      if (pending.isNotEmpty) {
        for (final p in pending) {
          final parsed = SmsWalletService.parse(p['body'] ?? '', p['sender'] ?? '');
          if (parsed == null) continue;
          final res = await SmsAutoSync.apply(parsed);
          if (res.startsWith('تم:')) done++;
        }
        await _clearPendingSms();
      }

      final plugin = SmsQuery();
      final messages = await plugin.getAllSms;
      for (final m in messages.take(30)) {
        final parsed = SmsWalletService.parse(m.body ?? '', m.sender ?? '');
        if (parsed == null) continue;
        final res = await SmsAutoSync.apply(parsed);
        if (res.startsWith('تم:')) done++;
      }

      if (done == 0) return 'مفيش رسايل جديدة';
      return 'تم تسجيل $done عملية';
    } catch (e) {
      return 'تعذر قراءة الرسايل: $e';
    }
  }
}
