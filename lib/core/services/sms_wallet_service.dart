enum SmsWalletType { vf, ip, unknown }

class ParsedSms {
  final SmsWalletType type;
  final bool isIn;
  final double amount;
  final double fee;
  final String phone;
  final String opId;
  final String raw;

  ParsedSms({
    required this.type,
    required this.isIn,
    required this.amount,
    required this.fee,
    required this.phone,
    required this.opId,
    required this.raw,
  });
}

class SmsWalletService {
  static ParsedSms? parse(String body, String sender) {
    final s = sender.toLowerCase();
    final b = body;

    // IP
    if (s.contains('ip') || b.contains('IP')) {
      return _parseIp(b);
    }

    // VF
    if (s.contains('vf') || s.contains('cash') || b.contains('Cash')) {
      return _parseVf(b);
    }

    return null;
  }

  static ParsedSms? _parseVf(String b) {
    // وارد: تم استلام مبلغ
    final inReg = RegExp(r'استلام.*?(\d+(?:\.\d+)?)\s*جنيه.*?من رقم\s*(01\d{9})');
    final inMatch = inReg.firstMatch(b);
    if (inMatch != null) {
      return ParsedSms(
        type: SmsWalletType.vf,
        isIn: true,
        amount: double.tryParse(inMatch.group(1) ?? '0') ?? 0,
        fee: 0,
        phone: inMatch.group(2) ?? '',
        opId: 'VF-${DateTime.now().millisecondsSinceEpoch}',
        raw: b,
      );
    }

    // صادر: تم تحويل مبلغ
    final outReg = RegExp(r'تحويل.*?(\d+(?:\.\d+)?)\s*جنيه.*?لرقم\s*(01\d{9})');
    final outMatch = outReg.firstMatch(b);
    if (outMatch != null) {
      return ParsedSms(
        type: SmsWalletType.vf,
        isIn: false,
        amount: double.tryParse(outMatch.group(1) ?? '0') ?? 0,
        fee: 0,
        phone: outMatch.group(2) ?? '',
        opId: 'VF-${DateTime.now().millisecondsSinceEpoch}',
        raw: b,
      );
    }

    // لو الصيغة مختلفة، رجع المبلغ بس من اول رقم جنيه
    final anyReg = RegExp(r'(\d+(?:\.\d+)?)\s*جنيه');
    final anyMatch = anyReg.firstMatch(b);
    final phoneReg = RegExp(r'(01\d{9})');
    final phoneMatch = phoneReg.firstMatch(b);
    if (anyMatch != null) {
      final isIn = b.contains('استلام') || b.contains('وصل') || b.contains('تم ايداع');
      return ParsedSms(
        type: SmsWalletType.vf,
        isIn: isIn,
        amount: double.tryParse(anyMatch.group(1) ?? '0') ?? 0,
        fee: 0,
        phone: phoneMatch?.group(1) ?? '',
        opId: 'VF-${DateTime.now().millisecondsSinceEpoch}',
        raw: b,
      );
    }
    return null;
  }

  static ParsedSms? _parseIp(String b) {
    final inReg = RegExp(r'استلام.*?(\d+(?:\.\d+)?)\s*جنيه.*?من\s*(.+?)\s');
    final inMatch = inReg.firstMatch(b);
    final anyReg = RegExp(r'(\d+(?:\.\d+)?)\s*جنيه');
    final anyMatch = anyReg.firstMatch(b);
    if (anyMatch == null) return null;

    final isIn = b.contains('استلام') || b.contains('وصل') || b.contains('تم ايداع');
    return ParsedSms(
      type: SmsWalletType.ip,
      isIn: isIn,
      amount: double.tryParse(anyMatch.group(1) ?? '0') ?? 0,
      fee: 0,
      phone: inMatch?.group(2) ?? 'IP',
      opId: 'IP-${DateTime.now().millisecondsSinceEpoch}',
      raw: b,
    );
  }
}
