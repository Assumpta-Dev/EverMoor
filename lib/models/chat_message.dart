import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  final String id;
  final String senderId;
  final String text;
  final DateTime? sentAt;
  final bool read;
  final bool edited;
  final List<String> deletedFor;
  final String mediaUrl;
  final String mediaType; // 'image' | 'video' | 'doc' | 'audio' | ''

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    this.sentAt,
    this.read = false,
    this.edited = false,
    this.deletedFor = const [],
    this.mediaUrl = '',
    this.mediaType = '',
  });

  factory ChatMessage.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return ChatMessage(
      id: doc.id,
      senderId: data['senderId'] ?? '',
      text: data['text'] ?? '',
      sentAt: (data['sentAt'] as Timestamp?)?.toDate(),
      read: data['read'] ?? false,
      edited: data['edited'] ?? false,
      deletedFor: List<String>.from(data['deletedFor'] ?? []),
      mediaUrl: data['mediaUrl'] ?? '',
      mediaType: data['mediaType'] ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'senderId': senderId,
        'text': text,
        'sentAt': FieldValue.serverTimestamp(),
        'read': false,
      };
}
