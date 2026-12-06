class Transaction {
  String id;
  String type;
  double amount;
  double profit;
  String date;
  String method;

  Transaction({required this.id, required this.type, required this.amount, required this.profit, required this.date, required this.method});

  Map<String, dynamic> toMap() => {'id': id, 'type': type, 'amount': amount, 'profit': profit, 'date': date, 'method': method};

  factory Transaction.fromMap(Map<dynamic, dynamic> map) => Transaction(
    id: map['id'] ?? '', type: map['type'] ?? '',
    amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
    profit: (map['profit'] as num?)?.toDouble() ?? 0.0,
    date: map['date'] ?? '', method: map['method'] ?? '',
  );
}
