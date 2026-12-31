class MachineOp {
  String id;
  String machineId;
  String service;
  String number;
  double amount;
  double commission;
  String date;

  MachineOp({
    required this.id,
    required this.machineId,
    required this.service,
    required this.number,
    required this.amount,
    required this.commission,
    required this.date,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'machineId': machineId,
        'service': service,
        'number': number,
        'amount': amount,
        'commission': commission,
        'date': date,
      };

  factory MachineOp.fromMap(Map<dynamic, dynamic> map) => MachineOp(
        id: map['id']?.toString() ?? '',
        machineId: map['machineId']?.toString() ?? '',
        service: map['service']?.toString() ?? '',
        number: map['number']?.toString() ?? '',
        amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
        commission: (map['commission'] as num?)?.toDouble() ?? 0.0,
        date: map['date']?.toString() ?? '',
      );
}
