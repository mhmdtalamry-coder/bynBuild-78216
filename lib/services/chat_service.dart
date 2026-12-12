import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';
import '../models/app_user.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';
import 'crypto_service.dart';

class ChatService {
  ChatService._();
  static final ChatService instance = ChatService._();

  final _db = FirebaseFirestore.instance;
  final _storage = FirebaseStorage.instance;
  final _crypto = CryptoService.instance;

  String chatIdFor(String a, String b) {
    final list = [a, b]..sort();
    return list.join('_');
  }

  Future<AppUser?> findUserByEmail(String email) async {
    final q = await _db.collection('users').where('email', isEqualTo: email.trim()).limit(1).get();
    if (q.docs.isEmpty) return null;
    return AppUser.fromMap(q.docs.first.id, q.docs.first.data());
  }

  Future<AppUser?> getUser(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return AppUser.fromMap(doc.id, doc.data()!);
  }

  Stream<AppUser?> watchUser(String uid) {
    return _db.collection('users').doc(uid).snapshots().map((d) {
      if (!d.exists) return null;
      return AppUser.fromMap(d.id, d.data()!);
    });
  }

  /// ينشئ المحادثة إن لم تكن موجودة، ويولّد مفتاح AES ويشفّره لكل طرف بمفتاحه العام.
  Future<ChatModel> getOrCreateChat(String myUid, AppUser me, AppUser other) async {
    final id = chatIdFor(myUid, other.uid);
    final ref = _db.collection('chats').doc(id);
    final existing = await ref.get();
    if (existing.exists) {
      return ChatModel.fromMap(id, existing.data()!);
    }
    final chatKey = _crypto.generateChatKey();
    final keys = {
      myUid: _crypto.encryptChatKeyForUser(chatKey, me.publicKey),
      other.uid: _crypto.encryptChatKeyForUser(chatKey, other.publicKey),
    };
    await ref.set({
      'participants': [myUid, other.uid],
      'keys': keys,
      'createdAt': DateTime.now().millisecondsSinceEpoch,
      'lastMessageCipher': '',
      'lastMessageIv': '',
      'lastMessageType': 'text',
      'lastMessageAt': DateTime.now().millisecondsSinceEpoch,
      'lastSenderId': '',
    });
    return ChatModel.fromMap(id, {
      'participants': [myUid, other.uid],
      'keys': keys,
    });
  }

  Stream<List<ChatModel>> watchMyChats(String myUid) {
    // الترتيب يتم في التطبيق لتفادي الحاجة لفهرس مركّب في فايرستور.
    return _db
        .collection('chats')
        .where('participants', arrayContains: myUid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) => ChatModel.fromMap(d.id, d.data())).toList();
      list.sort((a, b) {
        final at = a.lastMessageAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bt = b.lastMessageAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bt.compareTo(at);
      });
      return list;
    });
  }

  Stream<List<MessageModel>> watchMessages(String chatId) {
    return _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => MessageModel.fromMap(d.id, d.data())).toList());
  }

  Future<void> sendText({
    required ChatModel chat,
    required String myUid,
    required String text,
  }) async {
    final key = await _crypto.getChatKey(chat.id, myUid, chat.encryptedKeys[myUid]!);
    final (cipher, iv) = _crypto.encryptText(text, key);
    await _pushMessage(chat.id, myUid, cipher, iv, 'text');
  }

  Future<void> sendImage({
    required ChatModel chat,
    required String myUid,
    required File file,
  }) async {
    final ext = file.path.split('.').last;
    final path = 'chats/${chat.id}/${const Uuid().v4()}.$ext';
    final ref = _storage.ref().child(path);
    await ref.putFile(file);
    final url = await ref.getDownloadURL();
    final key = await _crypto.getChatKey(chat.id, myUid, chat.encryptedKeys[myUid]!);
    final (cipher, iv) = _crypto.encryptText(url, key);
    await _pushMessage(chat.id, myUid, cipher, iv, 'image');
  }

  Future<void> _pushMessage(String chatId, String senderId, String cipher, String iv, String type) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final msgRef = _db.collection('chats').doc(chatId).collection('messages').doc();
    await msgRef.set({
      'senderId': senderId,
      'cipherText': cipher,
      'iv': iv,
      'type': type,
      'timestamp': now,
      'read': false,
    });
    await _db.collection('chats').doc(chatId).update({
      'lastMessageCipher': cipher,
      'lastMessageIv': iv,
      'lastMessageType': type,
      'lastMessageAt': now,
      'lastSenderId': senderId,
    });
  }

  Future<void> markChatRead(String chatId, String myUid) async {
    final recent = await _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .limit(100)
        .get();
    final toUpdate = recent.docs.where((d) {
      final data = d.data();
      return data['senderId'] != myUid && data['read'] == false;
    });
    final batch = _db.batch();
    var any = false;
    for (final doc in toUpdate) {
      batch.update(doc.reference, {'read': true});
      any = true;
    }
    if (any) await batch.commit();
  }

  Future<String> decryptMessageContent(ChatModel chat, String myUid, String cipher, String iv) async {
    if (cipher.isEmpty) return '';
    final encKey = chat.encryptedKeys[myUid];
    if (encKey == null) return '⚠️ لا يمكن فك التشفير';
    final key = await _crypto.getChatKey(chat.id, myUid, encKey);
    return _crypto.decryptText(cipher, iv, key);
  }
}
