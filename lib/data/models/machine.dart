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

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'balance': balance,
      'totalCommission': totalCommission,
    };
  }

  factory Machine.fromMap(Map<dynamic, dynamic> map) {
    return Machine(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      balance: (map['balance'] as num?)?.toDouble() ?? 0.0,
      totalCommission: (map['totalCommission'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
