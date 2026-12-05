class Debt {
  String id;
  String customerName;
  double totalAmount;
  double paidAmount;
  String date;
  String note;

  Debt({
    required this.id,
    required this.customerName,
    required this.totalAmount,
    required this.paidAmount,
    required this.date,
    required this.note,
  });

  double get remaining => totalAmount - paidAmount;
  bool get isPaid => remaining <= 0;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'customerName': customerName,
      'totalAmount': totalAmount,
      'paidAmount': paidAmount,
      'date': date,
      'note': note,
    };
  }

  factory Debt.fromMap(Map<dynamic, dynamic> map) {
    return Debt(
      id: map['id'] ?? '',
      customerName: map['customerName'] ?? '',
      totalAmount: (map['totalAmount'] as num?)?.toDouble() ?? 0.0,
      paidAmount: (map['paidAmount'] as num?)?.toDouble() ?? 0.0,
      date: map['date'] ?? '',
      note: map['note'] ?? '',
    );
  }
}
