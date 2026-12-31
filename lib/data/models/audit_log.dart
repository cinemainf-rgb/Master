class AuditLog {
  String id;
  String action;
  String details;
  String date;

  AuditLog({
    required this.id,
    required this.action,
    required this.details,
    required this.date,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'action': action,
        'details': details,
        'date': date,
      };

  factory AuditLog.fromMap(Map<dynamic, dynamic> map) => AuditLog(
        id: map['id']?.toString() ?? '',
        action: map['action']?.toString() ?? '',
        details: map['details']?.toString() ?? '',
        date: map['date']?.toString() ?? '',
      );
}
