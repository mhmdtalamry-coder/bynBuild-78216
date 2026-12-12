import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/app_user.dart';
import '../models/chat_model.dart';
import '../theme/app_theme.dart';

class ChatTile extends StatelessWidget {
  final ChatModel chat;
  final AppUser other;
  final String decryptedPreview;
  final VoidCallback onTap;

  const ChatTile({
    super.key,
    required this.chat,
    required this.other,
    required this.decryptedPreview,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final time = chat.lastMessageAt != null ? DateFormat('h:mm a').format(chat.lastMessageAt!) : '';
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Stack(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.primary.withOpacity(0.15),
            backgroundImage: other.photoUrl.isNotEmpty ? CachedNetworkImageProvider(other.photoUrl) : null,
            child: other.photoUrl.isEmpty
                ? Text(
                    other.name.isNotEmpty ? other.name[0].toUpperCase() : '؟',
                    style: const TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.bold),
                  )
                : null,
          ),
          if (other.online)
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
        ],
      ),
      title: Text(other.name, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        decryptedPreview,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: Colors.grey.shade600),
      ),
      trailing: Text(time, style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
    );
  }
}
