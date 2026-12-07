class Transaction {
  String id;
  String type;
  double amount;
  double profit;
  String date;
  String method;
  String referenceId; // 🌟 عشان نعرف رقم المحفظة أو المكنة

  Transaction({required this.id, required this.type, required this.amount, required this.profit, required this.date, required this.method, required this.referenceId});

  Map<String, dynamic> toMap() => {'id': id, 'type': type, 'amount': amount, 'profit': profit, 'date': date, 'method': method, 'referenceId': referenceId};

  factory Transaction.fromMap(Map<dynamic, dynamic> map) => Transaction(
    id: map['id'] ?? '', type: map['type'] ?? '',
    amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
    profit: (map['profit'] as num?)?.toDouble() ?? 0.0,
    date: map['date'] ?? '', method: map['method'] ?? '',
    referenceId: map['referenceId'] ?? '',
  );
}
