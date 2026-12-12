import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/app_user.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../services/chat_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_background.dart';
import '../widgets/chat_bubble.dart';

class ChatScreen extends StatefulWidget {
  final AppUser me;
  final AppUser other;
  const ChatScreen({super.key, required this.me, required this.other});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _chatService = ChatService.instance;
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  ChatModel? _chat;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final chat = await _chatService.getOrCreateChat(widget.me.uid, widget.me, widget.other);
    if (mounted) setState(() => _chat = chat);
    await _chatService.markChatRead(chat.id, widget.me.uid);
  }

  Future<void> _sendText() async {
    final text = _textCtrl.text.trim();
    if (text.isEmpty || _chat == null) return;
    _textCtrl.clear();
    setState(() => _sending = true);
    try {
      await _chatService.sendText(chat: _chat!, myUid: widget.me.uid, text: text);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendImage() async {
    if (_chat == null) return;
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 75);
    if (picked == null) return;
    setState(() => _sending = true);
    try {
      await _chatService.sendImage(chat: _chat!, myUid: widget.me.uid, file: File(picked.path));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر إرسال الصورة، تحقق من الإنترنت')));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: StreamBuilder<AppUser?>(
          stream: _chatService.watchUser(widget.other.uid),
          initialData: widget.other,
          builder: (context, snap) {
            final other = snap.data ?? widget.other;
            return Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.white24,
                  backgroundImage: other.photoUrl.isNotEmpty ? CachedNetworkImageProvider(other.photoUrl) : null,
                  child: other.photoUrl.isEmpty
                      ? Text(other.name.isNotEmpty ? other.name[0].toUpperCase() : '؟')
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(other.name, style: const TextStyle(fontSize: 16)),
                      Text(
                        other.online ? 'متصل الآن' : 'غير متصل',
                        style: const TextStyle(fontSize: 11.5, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
      body: _chat == null
          ? const Center(child: CircularProgressIndicator())
          : ChatWallpaper(
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    color: AppColors.primary.withOpacity(0.08),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: const Text(
                      '🔒 الرسائل مشفّرة من طرف إلى طرف',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11.5, color: AppColors.primaryDark),
                    ),
                  ),
                  Expanded(
                    child: StreamBuilder<List<MessageModel>>(
                      stream: _chatService.watchMessages(_chat!.id),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        final messages = snapshot.data!;
                        if (messages.isEmpty) {
                          return const Center(
                            child: Text('لا رسائل بعد، ابدأ الحديث 👋', style: TextStyle(color: Colors.grey)),
                          );
                        }
                        return ListView.builder(
                          reverse: true,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          itemCount: messages.length,
                          itemBuilder: (context, i) {
                            final msg = messages[i];
                            final isMe = msg.senderId == widget.me.uid;
                            return FutureBuilder<String>(
                              future: _chatService.decryptMessageContent(_chat!, widget.me.uid, msg.cipherText, msg.iv),
                              builder: (context, contentSnap) {
                                if (!contentSnap.hasData) {
                                  return const SizedBox(height: 40);
                                }
                                return ChatBubble(
                                  isMe: isMe,
                                  type: msg.type,
                                  content: contentSnap.data!,
                                  time: msg.timestamp,
                                  read: msg.read,
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.image_outlined, color: AppColors.primary),
                            onPressed: _sending ? null : _sendImage,
                          ),
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                color: Theme.of(context).inputDecorationTheme.fillColor,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: TextField(
                                controller: _textCtrl,
                                minLines: 1,
                                maxLines: 4,
                                decoration: const InputDecoration(
                                  hintText: 'اكتب رسالة...',
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          CircleAvatar(
                            backgroundColor: AppColors.primary,
                            child: IconButton(
                              icon: _sending
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                  : const Icon(Icons.send, color: Colors.white, size: 20),
                              onPressed: _sending ? null : _sendText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
