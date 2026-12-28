import 'package:cloud_firestore/cloud_firestore.dart';

/// One message in an application's thread:
/// applications/{applicationId}/messages/{id}.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.text,
    this.createdAt,
  });

  final String id;
  final String senderId;
  final String senderName;

  /// 'customer' or 'staff'.
  final String senderRole;
  final String text;
  final DateTime? createdAt;

  static ChatMessage fromMap(String id, Map<String, dynamic> map) {
    final created = map['createdAt'];
    return ChatMessage(
      id: id,
      senderId: map['senderId'] as String? ?? '',
      senderName: map['senderName'] as String? ?? '',
      senderRole: map['senderRole'] as String? ?? '',
      text: map['text'] as String? ?? '',
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}
