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

    // لو مفيش مبلغ اصلا، سيبها
    final amountReg = RegExp(r'(\d+(?:\.\d+)?)\s*(جنيه|EGP|LE|ج\.م)');
    final amountMatch = amountReg.firstMatch(b);
    if (amountMatch == null) return null;

    final amount = double.tryParse(amountMatch.group(1) ?? '0') ?? 0;
    if (amount <= 0) return null;

    // نوع المحفظة من اسم المرسل
    SmsWalletType type = SmsWalletType.vf;
    if (s.contains('insta') || s.contains('ip') || b.toLowerCase().contains('instapay')) {
      type = SmsWalletType.ip;
    }

    // وارد ولا صادر
    bool isIn = true;
    final lowerB = b.toLowerCase();
    if (lowerB.contains('تحويل') && (lowerB.contains('تم تحويل') || lowerB.contains('لرقم') || lowerB.contains('الى'))) {
      // لو فيها "تم تحويل لرقم" يبقى صادر
      if (!lowerB.contains('استلام') && !lowerB.contains('وصل')) {
        isIn = false;
      }
    }
    if (lowerB.contains('استلام') || lowerB.contains('وصل') || lowerB.contains('تم ايداع') || lowerB.contains('received')) {
      isIn = true;
    }
    if (lowerB.contains('sent') || lowerB.contains('you sent')) {
      isIn = false;
    }

    // رقم الموبايل
    final phoneReg = RegExp(r'(01\d{9})');
    final phoneMatch = phoneReg.firstMatch(b);
    final phone = phoneMatch?.group(1) ?? '';

    return ParsedSms(
      type: type,
      isIn: isIn,
      amount: amount,
      fee: 0,
      phone: phone,
      opId: '${type.name}-$amount-$phone-${b.hashCode}',
      raw: b,
    );
  }
}
