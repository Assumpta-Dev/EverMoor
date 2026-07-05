import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a document in the top-level `chats` collection.
/// Doc ID is the two participant UIDs sorted and joined with an underscore,
/// e.g. "uidA_uidB", so a chat between any two people always resolves to
/// the same document (see FirestoreService.chatIdFor).
class ChatThread {
  final String id;
  final List<String> participants;
  final String lastMessage;
  final String lastSenderId;
  final DateTime? lastMessageAt;
  final int unreadCount;

  const ChatThread({
    required this.id,
    required this.participants,
    this.lastMessage = '',
    this.lastSenderId = '',
    this.lastMessageAt,
    this.unreadCount = 0,
  });

  factory ChatThread.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return ChatThread(
      id: doc.id,
      participants: List<String>.from(data['participants'] ?? []),
      lastMessage: data['lastMessage'] ?? '',
      lastSenderId: data['lastSenderId'] ?? '',
      lastMessageAt: (data['lastMessageAt'] as Timestamp?)?.toDate(),
      unreadCount: data['unreadCount'] ?? 0,
    );
  }

  String otherUserId(String myUid) =>
      participants.firstWhere((id) => id != myUid, orElse: () => '');
}
