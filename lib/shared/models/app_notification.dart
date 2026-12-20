import 'package:cloud_firestore/cloud_firestore.dart';

/// One in-app notification, stored at notifications/{id}.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.applicationId,
    required this.type,
    required this.read,
    this.createdAt,
  });

  final String id;

  /// The person who receives it.
  final String userId;
  final String title;
  final String body;
  final String applicationId;
  final String type;
  final bool read;
  final DateTime? createdAt;

  static AppNotification fromMap(String id, Map<String, dynamic> map) {
    final created = map['createdAt'];
    return AppNotification(
      id: id,
      userId: map['userId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      applicationId: map['applicationId'] as String? ?? '',
      type: map['type'] as String? ?? 'status',
      read: map['read'] as bool? ?? false,
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}
