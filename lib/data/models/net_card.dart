class NetCard {
  String id;
  String username;
  String password;
  String profile; // 20, 50, 100, 200
  String date;
  bool isPrinted;

  NetCard({
    required this.id,
    required this.username,
    required this.password,
    required this.profile,
    required this.date,
    this.isPrinted = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'password': password,
      'profile': profile,
      'date': date,
      'isPrinted': isPrinted,
    };
  }

  factory NetCard.fromMap(Map<dynamic, dynamic> map) {
    return NetCard(
      id: map['id'] ?? '',
      username: map['username'] ?? '',
      password: map['password'] ?? '',
      profile: map['profile'] ?? '',
      date: map['date'] ?? '',
      isPrinted: map['isPrinted'] ?? false,
    );
  }
}
