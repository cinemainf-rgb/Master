class Transaction {
  String id;
  String type;
  double amount;
  double profit;
  String date;
  String method;
  String referenceId;
  String note;

  Transaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.profit,
    required this.date,
    required this.method,
    required this.referenceId,
    this.note = '',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type,
        'amount': amount,
        'profit': profit,
        'date': date,
        'method': method,
        'referenceId': referenceId,
        'note': note,
      };

  factory Transaction.fromMap(Map<dynamic, dynamic> map) => Transaction(
        id: map['id']?.toString() ?? '',
        type: map['type']?.toString() ?? '',
        amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
        profit: (map['profit'] as num?)?.toDouble() ?? 0.0,
        date: map['date']?.toString() ?? '',
        method: map['method']?.toString() ?? '',
        referenceId: map['referenceId']?.toString() ?? '',
        note: map['note']?.toString() ?? '',
      );
}
