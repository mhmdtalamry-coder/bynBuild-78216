import 'package:flutter/material.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';

class NewChatScreen extends StatefulWidget {
  const NewChatScreen({super.key});

  @override
  State<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends State<NewChatScreen> {
  final emailCtrl = TextEditingController();
  bool loading = false;
  String? error;

  Future<void> _search() async {
    final email = emailCtrl.text.trim();
    if (email.isEmpty) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final me = AuthService.instance.currentUser;
      if (email == me?.email) {
        setState(() => error = 'لا يمكنك بدء محادثة مع نفسك');
        return;
      }
      final user = await ChatService.instance.findUserByEmail(email);
      if (user == null) {
        setState(() => error = 'لا يوجد مستخدم مسجّل بهذا البريد في واتشات');
        return;
      }
      if (mounted) Navigator.pop(context, user);
    } catch (e) {
      setState(() => error = 'تعذّر البحث، تحقق من الإنترنت');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('محادثة جديدة')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'أدخل البريد الإلكتروني للشخص المسجّل في واتشات لبدء محادثة مشفّرة معه',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                hintText: 'email@example.com',
                prefixIcon: Icon(Icons.search),
              ),
              onSubmitted: (_) => _search(),
            ),
            if (error != null) ...[
              const SizedBox(height: 10),
              Text(error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: loading ? null : _search,
              child: loading
                  ? const SizedBox(
                      height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('بدء المحادثة'),
            ),
          ],
        ),
      ),
    );
  }
}
