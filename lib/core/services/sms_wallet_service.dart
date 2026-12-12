import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:hive_flutter/hive_flutter.dart';

enum SmsWalletType { vodafone, instapay }
enum SmsDirection { incoming, outgoing }

class ParsedSms {
  final SmsWalletType type;
  final SmsDirection direction;
  final double amount;
  final double fee;
  final double? balanceFromSms;
  final String operationId;
  final String? walletPhone;
  final String raw;
  final DateTime date;
  ParsedSms({
    required this.type,
    required this.direction,
    required this.amount,
    required this.fee,
    required this.operationId,
    required this.raw,
    required this.date,
    this.balanceFromSms,
    this.walletPhone,
  });
}

class SmsWalletService {
  static const String _processedBox = 'sms_processed_ids';

  static Future<bool> ensurePermission() async {
    var s = await Permission.sms.status;
    if (!s.isGranted) s = await Permission.sms.request();
    return s.isGranted;
  }

  static Future<List<ParsedSms>> fetchNewSms() async {
    final ok = await ensurePermission();
    if (!ok) return [];
    final query = SmsQuery();
    final messages = await query.querySms(kinds: [SmsQueryKind.inbox], count: 100);
    final processed = await Hive.openBox<String>(_processedBox);
    final List<ParsedSms> out = [];
    for (final m in messages) {
      final parsed = parseSms(m.body ?? '', m.date ?? DateTime.now());
      if (parsed == null) continue;
      if (processed.containsKey(parsed.operationId)) continue;
      out.add(parsed);
    }
    return out;
  }

  static Future<void> markProcessed(String operationId) async {
    final box = await Hive.openBox<String>(_processedBox);
    await box.put(operationId, DateTime.now().toIso8601String());
  }

  static ParsedSms? parseSms(String body, DateTime date) {
    final b = body.replaceAll('\n', ' ');
    // فودافون وارد
    if (b.contains('تم استلام مبلغ')) {
      final amt = _num(b, r'تم استلام مبلغ\s*([\d,.]+)');
      final bal = _num(b, r'رصيدك الحالي:\s*([\d,.]+)');
      final op = _str(b, r'رقم العملية:\s*(\d+)');
      final phone = _str(b, r'على رقم محفظتك\s*(01\d{9})');
      if (amt != null && op != null) {
        return ParsedSms(type: SmsWalletType.vodafone, direction: SmsDirection.incoming, amount: amt, fee: 0, balanceFromSms: bal, operationId: 'VF-$op', walletPhone: phone, raw: body, date: date);
      }
    }
    // فودافون صادر
    if (b.contains('تم تحويل') && b.contains('مصاريف الخدمة')) {
      final amt = _num(b, r'تم تحويل\s*([\d,.]+)');
      final fee = _num(b, r'مصاريف الخدمة\s*([\d,.]+)') ?? 0;
      final bal = _num(b, r'الحالي\s*([\d,.]+)');
      final op = _str(b, r'رقم العملية\s*:\s*(\d+)');
      if (amt != null && op != null) {
        return ParsedSms(type: SmsWalletType.vodafone, direction: SmsDirection.outgoing, amount: amt, fee: fee, balanceFromSms: bal, operationId: 'VF-$op', raw: body, date: date);
      }
    }
    // انستا وارد
    if (b.contains('تم إضافة تحويل لحظي')) {
      final amt = _num(b, r'بمبلغ\s*([\d,.]+)');
      final op = _str(b, r'رقم مرجعي\s*(\d+)');
      if (amt != null && op != null) {
        return ParsedSms(type: SmsWalletType.instapay, direction: SmsDirection.incoming, amount: amt, fee: 0, operationId: 'IP-$op', raw: body, date: date);
      }
    }
    // انستا صادر
    if (b.contains('تم تنفيذ تحويل لحظي')) {
      final amt = _num(b, r'بمبلغ\s*([\d,.]+)');
      final op = _str(b, r'رقم مرجعي\s*(\d+)');
      if (amt != null && op != null) {
        return ParsedSms(type: SmsWalletType.instapay, direction: SmsDirection.outgoing, amount: amt, fee: 0, operationId: 'IP-$op', raw: body, date: date);
      }
    }
    return null;
  }

  static double? _num(String text, String pattern) {
    final m = RegExp(pattern).firstMatch(text);
    if (m == null) return null;
    return double.tryParse(m.group(1)!.replaceAll(',', ''));
  }

  static String? _str(String text, String pattern) {
    final m = RegExp(pattern).firstMatch(text);
    return m?.group(1)?.trim();
  }
}
