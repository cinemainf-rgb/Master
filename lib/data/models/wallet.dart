class Wallet {
  String id;
  String name;
  double balance;
  double limit;
  double usedLimit;
  String monthKey;

  Wallet({required this.id, required this.name, required this.balance, required this.limit, required this.usedLimit, required this.monthKey});

  double get remainingLimit => limit > 0 ? (limit - usedLimit) : 999999999;

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'balance': balance, 'limit': limit, 'usedLimit': usedLimit, 'monthKey': monthKey};

  factory Wallet.fromMap(Map<dynamic, dynamic> map) => Wallet(
    id: map['id'] ?? '', name: map['name'] ?? '',
    balance: (map['balance'] as num?)?.toDouble() ?? 0.0,
    limit: (map['limit'] as num?)?.toDouble() ?? 0.0,
    usedLimit: (map['usedLimit'] as num?)?.toDouble() ?? 0.0,
    monthKey: map['monthKey'] ?? '',
  );
}
