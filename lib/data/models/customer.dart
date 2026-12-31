class Customer {
  String id;
  String name;
  double totalDebt;
  double paidAmount;
  String date;

  Customer({
    required this.id,
    required this.name,
    required this.totalDebt,
    required this.paidAmount,
    required this.date,
  });

  double get remaining => totalDebt - paidAmount;

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'totalDebt': totalDebt,
        'paidAmount': paidAmount,
        'date': date,
      };

  factory Customer.fromMap(Map<dynamic, dynamic> map) => Customer(
        id: map['id']?.toString() ?? '',
        name: map['name']?.toString() ?? '',
        totalDebt: (map['totalDebt'] as num?)?.toDouble() ?? 0.0,
        paidAmount: (map['paidAmount'] as num?)?.toDouble() ?? 0.0,
        date: map['date']?.toString() ?? '',
      );
}
