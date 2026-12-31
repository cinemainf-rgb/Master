class Machine {
  String id;
  String name;
  double balance;
  double totalCommission;

  Machine({
    required this.id,
    required this.name,
    required this.balance,
    required this.totalCommission,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'balance': balance,
        'totalCommission': totalCommission,
      };

  factory Machine.fromMap(Map<dynamic, dynamic> map) => Machine(
        id: map['id']?.toString() ?? '',
        name: map['name']?.toString() ?? '',
        balance: (map['balance'] as num?)?.toDouble() ?? 0.0,
        totalCommission: (map['totalCommission'] as num?)?.toDouble() ?? 0.0,
      );
}
