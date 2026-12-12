import 'dart:math';
import 'dart:typed_data';
import 'package:basic_utils/basic_utils.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pointycastle/export.dart' show RSAPublicKey, RSAPrivateKey;

/// خدمة التشفير: كل مستخدم يملك زوج مفاتيح RSA (عام/خاص).
/// المفتاح الخاص لا يغادر الجهاز أبداً (مخزّن في Secure Storage).
/// كل محادثة لها مفتاح AES-256 عشوائي يُشفَّر بمفتاح RSA العام لكل طرف،
/// وجميع الرسائل (نص أو رابط صورة) تُشفَّر بهذا المفتاح قبل رفعها لفايرستور.
class CryptoService {
  CryptoService._();
  static final CryptoService instance = CryptoService._();

  final _secure = const FlutterSecureStorage();
  final Map<String, enc.Key> _chatKeyCache = {};

  String _privKeyStorageKey(String uid) => 'watchat_priv_$uid';

  /// يولّد زوج مفاتيح RSA جديد ويخزّن الخاص محليًا، ويعيد العام كنص PEM.
  Future<String> generateAndStoreKeyPair(String uid) async {
    final pair = CryptoUtils.generateRSAKeyPair(keySize: 2048);
    final pub = pair.publicKey as RSAPublicKey;
    final priv = pair.privateKey as RSAPrivateKey;
    final pubPem = CryptoUtils.encodeRSAPublicKeyToPem(pub);
    final privPem = CryptoUtils.encodeRSAPrivateKeyToPem(priv);
    await _secure.write(key: _privKeyStorageKey(uid), value: privPem);
    return pubPem;
  }

  Future<bool> hasLocalPrivateKey(String uid) async {
    final v = await _secure.read(key: _privKeyStorageKey(uid));
    return v != null && v.isNotEmpty;
  }

  Future<RSAPrivateKey> _myPrivateKey(String uid) async {
    final pem = await _secure.read(key: _privKeyStorageKey(uid));
    if (pem == null) {
      throw Exception('مفتاح التشفير الخاص غير موجود على هذا الجهاز');
    }
    return CryptoUtils.rsaPrivateKeyFromPem(pem);
  }

  RSAPublicKey publicKeyFromPem(String pem) => CryptoUtils.rsaPublicKeyFromPem(pem);

  /// يولّد مفتاح AES-256 عشوائي جديد لمحادثة.
  enc.Key generateChatKey() => enc.Key.fromSecureRandom(32);

  /// يشفّر مفتاح AES الخاص بالمحادثة بمفتاح RSA العام لمستخدم معيّن.
  String encryptChatKeyForUser(enc.Key chatKey, String recipientPublicKeyPem) {
    final pubKey = publicKeyFromPem(recipientPublicKeyPem);
    final rsa = enc.Encrypter(enc.RSA(publicKey: pubKey, encoding: enc.RSAEncoding.OAEP));
    final encrypted = rsa.encryptBytes(chatKey.bytes);
    return encrypted.base64;
  }

  /// يفك تشفير مفتاح AES الخاص بالمحادثة باستخدام المفتاح الخاص لهذا الجهاز.
  Future<enc.Key> decryptChatKeyForMe(String uid, String encryptedKeyBase64) async {
    final priv = await _myPrivateKey(uid);
    final rsa = enc.Encrypter(enc.RSA(privateKey: priv, encoding: enc.RSAEncoding.OAEP));
    final bytes = rsa.decryptBytes(enc.Encrypted.fromBase64(encryptedKeyBase64));
    return enc.Key(Uint8List.fromList(bytes));
  }

  /// يحصل على مفتاح المحادثة (من الذاكرة المؤقتة أو بفك تشفيره) ويخزّنه مؤقتًا.
  Future<enc.Key> getChatKey(String chatId, String uid, String encryptedKeyBase64) async {
    if (_chatKeyCache.containsKey(chatId)) return _chatKeyCache[chatId]!;
    final key = await decryptChatKeyForMe(uid, encryptedKeyBase64);
    _chatKeyCache[chatId] = key;
    return key;
  }

  /// تشفير نص عادي، يعيد (النص المشفّر base64, متجه التهيئة base64).
  (String, String) encryptText(String plainText, enc.Key key) {
    final iv = enc.IV.fromSecureRandom(12);
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
    final encrypted = encrypter.encrypt(plainText, iv: iv);
    return (encrypted.base64, iv.base64);
  }

  String decryptText(String cipherBase64, String ivBase64, enc.Key key) {
    try {
      final iv = enc.IV.fromBase64(ivBase64);
      final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
      return encrypter.decrypt(enc.Encrypted.fromBase64(cipherBase64), iv: iv);
    } catch (_) {
      return '⚠️ تعذّر فك التشفير';
    }
  }

  String randomId(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rnd = Random.secure();
    return List.generate(length, (_) => chars[rnd.nextInt(chars.length)]).join();
  }
}
