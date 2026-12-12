class ChatModel {
  final String id;
  final List<String> participants;
  final Map<String, String> encryptedKeys; // uid -> مفتاح AES مشفّر بمفتاح RSA العام لصاحبه
  final String lastMessageCipher;
  final String lastMessageIv;
  final String lastMessageType;
  final DateTime? lastMessageAt;
  final String lastSenderId;

  ChatModel({
    required this.id,
    required this.participants,
    required this.encryptedKeys,
    this.lastMessageCipher = '',
    this.lastMessageIv = '',
    this.lastMessageType = 'text',
    this.lastMessageAt,
    this.lastSenderId = '',
  });

  factory ChatModel.fromMap(String id, Map<String, dynamic> map) {
    return ChatModel(
      id: id,
      participants: List<String>.from(map['participants'] ?? []),
      encryptedKeys: Map<String, String>.from(map['keys'] ?? {}),
      lastMessageCipher: map['lastMessageCipher'] ?? '',
      lastMessageIv: map['lastMessageIv'] ?? '',
      lastMessageType: map['lastMessageType'] ?? 'text',
      lastMessageAt: map['lastMessageAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['lastMessageAt'])
          : null,
      lastSenderId: map['lastSenderId'] ?? '',
    );
  }

  String otherUid(String myUid) => participants.firstWhere((p) => p != myUid, orElse: () => '');
}
