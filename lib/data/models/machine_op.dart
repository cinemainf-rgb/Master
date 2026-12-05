class MachineOp {
  String id;
  String machineId;
  String service;
  double amount;
  double commission;
  String date;

  MachineOp({
    required this.id,
    required this.machineId,
    required this.service,
    required this.amount,
    required this.commission,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id, 'machineId': machineId, 'service': service,
      'amount': amount, 'commission': commission, 'date': date,
    };
  }

  factory MachineOp.fromMap(Map<dynamic, dynamic> map) {
    return MachineOp(
      id: map['id'] ?? '',
      machineId: map['machineId'] ?? '',
      service: map['service'] ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      commission: (map['commission'] as num?)?.toDouble() ?? 0.0,
      date: map['date'] ?? '',
    );
  }
}
