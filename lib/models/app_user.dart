class AppUser {
  final String uid;
  final String name;
  final String email;
  final String publicKey;
  final String photoUrl;
  final String status;
  final bool online;
  final DateTime? lastSeen;

  AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.publicKey,
    this.photoUrl = '',
    this.status = 'متاح',
    this.online = false,
    this.lastSeen,
  });

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) {
    return AppUser(
      uid: uid,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      publicKey: map['publicKey'] ?? '',
      photoUrl: map['photoUrl'] ?? '',
      status: map['status'] ?? 'متاح',
      online: map['online'] ?? false,
      lastSeen: map['lastSeen'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['lastSeen'])
          : null,
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'name': name,
        'email': email,
        'publicKey': publicKey,
        'photoUrl': photoUrl,
        'status': status,
        'online': online,
        'lastSeen': lastSeen?.millisecondsSinceEpoch,
      };
}
