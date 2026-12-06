class NetCard {
  String id;
  String username;
  String password;
  String profile;
  String date;

  NetCard({required this.id, required this.username, required this.password, required this.profile, required this.date});

  Map<String, dynamic> toMap() => {'id': id, 'username': username, 'password': password, 'profile': profile, 'date': date};

  factory NetCard.fromMap(Map<dynamic, dynamic> map) => NetCard(
    id: map['id'] ?? '', username: map['username'] ?? '',
    password: map['password'] ?? '', profile: map['profile'] ?? '', date: map['date'] ?? '',
  );
}
