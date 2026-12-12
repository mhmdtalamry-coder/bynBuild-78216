import 'package:flutter/material.dart';
import '../models/app_user.dart';
import '../models/chat_model.dart';
import '../services/chat_service.dart';
import '../widgets/chat_tile.dart';
import 'chat_screen.dart';
import 'new_chat_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  final String uid;
  const HomeScreen({super.key, required this.uid});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _chatService = ChatService.instance;
  AppUser? me;

  @override
  void initState() {
    super.initState();
    _loadMe();
  }

  Future<void> _loadMe() async {
    final user = await _chatService.getUser(widget.uid);
    if (mounted) setState(() => me = user);
  }

  @override
  Widget build(BuildContext context) {
    if (me == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('واتشات'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ProfileScreen(me: me!)),
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<ChatModel>>(
        stream: _chatService.watchMyChats(widget.uid),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final chats = snapshot.data!;
          if (chats.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 12),
                  const Text('لا توجد محادثات بعد'),
                  const SizedBox(height: 4),
                  const Text('اضغط + لبدء محادثة جديدة', style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }
          return ListView.separated(
            itemCount: chats.length,
            separatorBuilder: (_, __) => const Divider(height: 1, indent: 80),
            itemBuilder: (context, i) {
              final chat = chats[i];
              final otherUid = chat.otherUid(widget.uid);
              return FutureBuilder<AppUser?>(
                future: _chatService.getUser(otherUid),
                builder: (context, userSnap) {
                  if (!userSnap.hasData || userSnap.data == null) {
                    return const SizedBox.shrink();
                  }
                  final other = userSnap.data!;
                  return FutureBuilder<String>(
                    future: chat.lastMessageCipher.isEmpty
                        ? Future.value('ابدأ المحادثة الآن')
                        : _chatService.decryptMessageContent(
                            chat, widget.uid, chat.lastMessageCipher, chat.lastMessageIv),
                    builder: (context, previewSnap) {
                      var preview = previewSnap.data ?? '...';
                      if (chat.lastMessageType == 'image' && previewSnap.hasData && chat.lastMessageCipher.isNotEmpty) {
                        preview = '📷 صورة';
                      }
                      return ChatTile(
                        chat: chat,
                        other: other,
                        decryptedPreview: preview,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatScreen(me: me!, other: other),
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final other = await Navigator.push<AppUser>(
            context,
            MaterialPageRoute(builder: (_) => const NewChatScreen()),
          );
          if (other != null && mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ChatScreen(me: me!, other: other)),
            );
          }
        },
        child: const Icon(Icons.chat),
      ),
    );
  }
}
