class Wallet {
  String id;
  String name;
  double balance;
  double limit;
  double usedLimit;
  String monthKey;
  String type; // 【entity-vodafone¦canonical_name=vodafone】 - instapay
  String phone; // رقم المحفظة لو فودافون

  Wallet({
    required this.id,
    required this.name,
    required this.balance,
    required this.limit,
    required this.usedLimit,
    required this.monthKey,
    this.type = '【entity-vodafone¦canonical_name=vodafone】',
    this.phone = '',
  });

  double get remainingLimit => limit > 0 ? (limit - usedLimit) : 999999999;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'balance': balance,
    'limit': limit,
    'usedLimit': usedLimit,
    'monthKey': monthKey,
    'type': type,
    'phone': phone,
  };

  factory Wallet.fromMap(Map<dynamic, dynamic> map) {
    final name = (map['name'] ?? '').toString();
    String oldType = (map['type'] ?? '').toString();
    if (oldType.isEmpty) {
      if (name.contains('انستا') || name.contains('لحظي') || name.toLowerCase().contains('insta')) {
        oldType = 'instapay';
      } else {
        oldType = '【entity-vodafone¦canonical_name=vodafone】';
      }
    }
    String oldPhone = (map['phone'] ?? '').toString();
    if (oldPhone.isEmpty) {
      final m = RegExp(r'01\d{9}').firstMatch(name);
      oldPhone = m?.group(0) ?? '';
    }
    return Wallet(
      id: map['id'] ?? '',
      name: name,
      balance: (map['balance'] as num?)?.toDouble() ?? 0.0,
      limit: (map['limit'] as num?)?.toDouble() ?? 0.0,
      usedLimit: (map['usedLimit'] as num?)?.toDouble() ?? 0.0,
      monthKey: map['monthKey'] ?? '',
      type: oldType,
      phone: oldPhone,
    );
  }
}
