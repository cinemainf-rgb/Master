class Transaction {
  final String id;
  final String type;
  final double amount;
  final double profit;
  final String date;
  final String method;
  final String? referenceId; // 🌟 اختياري

  Transaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.profit,
    required this.date,
    required this.method,
    this.referenceId, // 🌟 من غير required
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'amount': amount,
      'profit': profit,
      'date': date,
      'method': method,
      'referenceId': referenceId,
    };
  }

  factory Transaction.fromMap(Map<dynamic, dynamic> map) {
    return Transaction(
      id: map['id'] ?? '',
      type: map['type'] ?? '',
      amount: (map['amount'] as num? ?? 0).toDouble(),
      profit: (map['profit'] as num? ?? 0).toDouble(),
      date: map['date'] ?? '',
      method: map['method'] ?? '',
      referenceId: map['referenceId'] as String?,
    );
  }
}
