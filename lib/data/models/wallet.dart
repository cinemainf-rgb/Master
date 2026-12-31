class Wallet {
  String id;
  String name;
  double balance;
  double limit;
  double usedLimit;
  String monthKey;
  String type;
  String phone;

  Wallet({
    required this.id,
    required this.name,
    required this.balance,
    required this.limit,
    required this.usedLimit,
    required this.monthKey,
    this.type = 'vodafone',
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
    final name = map['name']?.toString() ?? '';
    String type = map['type']?.toString() ?? '';
    if (type.isEmpty || type.contains('entity')) {
      if (name.contains('انستا') || name.toLowerCase().contains('insta')) {
        type = 'instapay';
      } else {
        type = 'vodafone';
      }
    }
    String phone = map['phone']?.toString() ?? '';
    if (phone.isEmpty) {
      final m = RegExp(r'01\d{9}').firstMatch(name);
      phone = m?.group(0) ?? '';
    }
    return Wallet(
      id: map['id']?.toString() ?? '',
      name: name,
      balance: (map['balance'] as num?)?.toDouble() ?? 0.0,
      limit: (map['limit'] as num?)?.toDouble() ?? 0.0,
      usedLimit: (map['usedLimit'] as num?)?.toDouble() ?? 0.0,
      monthKey: map['monthKey']?.toString() ?? '',
      type: type,
      phone: phone,
    );
  }
}
