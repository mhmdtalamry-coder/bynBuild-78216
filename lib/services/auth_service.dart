import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'crypto_service.dart';

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  Stream<User?> get authState => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<String> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    final uid = cred.user!.uid;
    final publicKey = await CryptoService.instance.generateAndStoreKeyPair(uid);
    await _db.collection('users').doc(uid).set({
      'uid': uid,
      'name': name,
      'email': email,
      'publicKey': publicKey,
      'photoUrl': '',
      'status': 'متاح',
      'online': true,
      'lastSeen': DateTime.now().millisecondsSinceEpoch,
    });
    await cred.user!.updateDisplayName(name);
    return uid;
  }

  Future<String> login({required String email, required String password}) async {
    final cred = await _auth.signInWithEmailAndPassword(email: email, password: password);
    final uid = cred.user!.uid;
    // إذا تبدّل الجهاز ولا يوجد مفتاح خاص محليًا، يجب توليد زوج جديد
    // وتحديثه في فايرستور (محادثاته القديمة لن تُفك إلا من الجهاز الأصلي - هذا سلوك متوقع لتشفير طرف-لطرف حقيقي).
    final hasKey = await CryptoService.instance.hasLocalPrivateKey(uid);
    if (!hasKey) {
      final publicKey = await CryptoService.instance.generateAndStoreKeyPair(uid);
      await _db.collection('users').doc(uid).update({'publicKey': publicKey});
    }
    await _db.collection('users').doc(uid).update({
      'online': true,
      'lastSeen': DateTime.now().millisecondsSinceEpoch,
    });
    return uid;
  }

  Future<void> setOnline(bool online) async {
    final uid = currentUser?.uid;
    if (uid == null) return;
    await _db.collection('users').doc(uid).update({
      'online': online,
      'lastSeen': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> logout() async {
    await setOnline(false);
    await _auth.signOut();
  }

  String friendlyError(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'email-already-in-use':
          return 'هذا البريد مستخدم بالفعل';
        case 'invalid-email':
          return 'صيغة البريد غير صحيحة';
        case 'weak-password':
          return 'كلمة المرور ضعيفة جدًا (6 أحرف على الأقل)';
        case 'user-not-found':
        case 'invalid-credential':
        case 'wrong-password':
          return 'البريد أو كلمة المرور غير صحيحة';
        case 'network-request-failed':
          return 'لا يوجد اتصال بالإنترنت';
        default:
          return 'حدث خطأ: ${e.message ?? e.code}';
      }
    }
    return 'حدث خطأ غير متوقع';
  }
}
