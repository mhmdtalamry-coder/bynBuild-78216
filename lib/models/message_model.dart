class MessageModel {
  final String id;
  final String senderId;
  final String cipherText;
  final String iv;
  final String type; // text | image
  final DateTime timestamp;
  final bool read;

  MessageModel({
    required this.id,
    required this.senderId,
    required this.cipherText,
    required this.iv,
    required this.type,
    required this.timestamp,
    this.read = false,
  });

  factory MessageModel.fromMap(String id, Map<String, dynamic> map) {
    return MessageModel(
      id: id,
      senderId: map['senderId'] ?? '',
      cipherText: map['cipherText'] ?? '',
      iv: map['iv'] ?? '',
      type: map['type'] ?? 'text',
      timestamp: map['timestamp'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['timestamp'])
          : DateTime.now(),
      read: map['read'] ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'senderId': senderId,
        'cipherText': cipherText,
        'iv': iv,
        'type': type,
        'timestamp': timestamp.millisecondsSinceEpoch,
        'read': read,
      };
}
