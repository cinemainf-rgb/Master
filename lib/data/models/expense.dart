class Expense {
  String id;
  String title;
  double amount;
  String date;

  Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'amount': amount,
        'date': date,
      };

  factory Expense.fromMap(Map<dynamic, dynamic> map) => Expense(
        id: map['id']?.toString() ?? '',
        title: map['title']?.toString() ?? '',
        amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
        date: map['date']?.toString() ?? '',
      );
}
