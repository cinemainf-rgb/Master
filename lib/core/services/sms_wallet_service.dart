enum SmsWalletType { vf, ip, unknown }

class ParsedSms {
  final SmsWalletType type;
  final bool isIn;
  final double amount;
  final double fee;
  final String phone;
  final String customerName;
  final String opId;
  final String raw;
  final String sender;

  ParsedSms({
    required this.type,
    required this.isIn,
    required this.amount,
    required this.fee,
    required this.phone,
    required this.customerName,
    required this.opId,
    required this.raw,
    required this.sender,
  });
}

class SmsWalletService {
  static ParsedSms? parse(String body, String sender) {
    final b = body.trim();
    final s = sender.toLowerCase();

    // ===== إنستاباي =====
    if (b.contains('تحويل لحظي') && b.contains('بطاقتكم مسبقة الدفع')) {
      bool isIn = b.contains('إضافة تحويل لحظي');
      final amountMatch = RegExp(r'(\d+(?:\.\d+)?)\s*جم').firstMatch(b);
      final amount = double.tryParse(amountMatch?.group(1) ?? '') ?? 0;
      if (amount <= 0) return null;

      String customerName = '';
      if (isIn) {
        final m = RegExp(r'من\s+([A-Za-z\s]+)\s*رقم').firstMatch(b);
        customerName = m?.group(1)?.trim() ?? '';
      } else {
        final m = RegExp(r'إلى\s+([A-Za-z\s]+?)\s+مرجعي').firstMatch(b);
        customerName = m?.group(1)?.replaceAll('*', '').trim() ?? '';
      }

      return ParsedSms(
        type: SmsWalletType.ip,
        isIn: isIn,
        amount: amount,
        fee: 0,
        phone: '',
        customerName: customerName,
        opId: '${SmsWalletType.ip.name}-$amount-${customerName.hashCode}-${b.hashCode}',
        raw: b,
        sender: sender,
      );
    }

    // ===== فودافون كاش =====
    final isVF = s.contains('vodafone') || s.contains('فودافون') || b.contains('فودافون') || b.contains('كاش');
    if (isVF) {
      bool? isIn;
      if (b.contains('تم استلام مبلغ')) isIn = true;
      if (b.contains('تم تحويل') && b.contains('لرقم')) isIn = false;
      if (isIn == null) return null;

      final amountMatch = RegExp(r'(?:مبلغ|تحويل)\s+(\d+(?:\.\d+)?)\s*جنيه').firstMatch(b);
      final amount = double.tryParse(amountMatch?.group(1) ?? '') ?? 0;
      if (amount <= 0) return null;

      final phoneMatch = RegExp(r'(01\d{9})').firstMatch(b);
      final phone = phoneMatch?.group(1) ?? '';

      double fee = 0;
      final feeMatch = RegExp(r'مصاريف الخدمة\s+(\d+(?:\.\d+)?)').firstMatch(b);
      if (feeMatch != null) fee = double.tryParse(feeMatch.group(1) ?? '0') ?? 0;

      return ParsedSms(
        type: SmsWalletType.vf,
        isIn: isIn,
        amount: amount,
        fee: fee,
        phone: phone,
        customerName: '',
        opId: '${SmsWalletType.vf.name}-$amount-$phone-${b.hashCode}',
        raw: b,
        sender: sender,
      );
    }

    return null;
  }
}
