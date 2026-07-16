import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/app_user.dart';
import '../../models/chat_thread.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/user_list_tile.dart';
import 'chat_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  late final FirestoreService _firestore;
  late final Stream<List<ChatThread>> _chatsStream;
  late final String _myUid;

  @override
  void initState() {
    super.initState();
    _firestore = FirestoreService();
    _myUid = context.read<AppAuthProvider>().firebaseUser!.uid;
    _chatsStream = _firestore.watchMyChats(_myUid);
  }

  String _formatThreadTime(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(dt.year, dt.month, dt.day);
    if (day == today) return DateFormat('HH:mm').format(dt);
    if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return DateFormat('dd/MM/yyyy').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: StreamBuilder<List<ChatThread>>(
        stream: _chatsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.pink));
          }
          final chats = snapshot.data ?? [];
          if (chats.isEmpty) {
            return const Center(
              child: Text('No conversations yet — say hi to someone from Home!'),
            );
          }
          return ListView.separated(
            itemCount: chats.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final chat = chats[i];
              final otherUid = chat.otherUserId(_myUid);
              return FutureBuilder<AppUser?>(
                future: _firestore.getUser(otherUid),
                builder: (context, userSnap) {
                  final user = userSnap.data;
                  if (user == null) return const SizedBox.shrink();
                  final preview = chat.lastSenderId == _myUid
                      ? 'You: ${chat.lastMessage}'
                      : chat.lastMessage;
                  return UserListTile(
                    user: user,
                    subtitle: preview,
                    trailing: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (chat.lastMessageAt != null)
                          Text(
                            _formatThreadTime(chat.lastMessageAt!),
                            style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
                          ),
                        if (chat.unreadCount > 0 && chat.lastSenderId != _myUid) ...[
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.pink,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              chat.unreadCount > 99 ? '99+' : '${chat.unreadCount}',
                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ],
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => ChatScreen(otherUser: user)),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
