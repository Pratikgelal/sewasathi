import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_constants.dart';
import '../models/chat_message.dart';

class MessageService {
  MessageService(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _col(String applicationId) => _db
      .collection(AppConstants.applicationsCollection)
      .doc(applicationId)
      .collection(AppConstants.messagesSubcollection);

  /// Oldest first. A message that is still being saved has no time yet,
  /// so it is treated as "now" and appears at the end.
  Stream<List<ChatMessage>> watch(String applicationId) {
    return _col(applicationId).snapshots().map((snap) {
      final list = snap.docs
          .map((d) => ChatMessage.fromMap(d.id, d.data()))
          .toList();
      final now = DateTime.now();
      list.sort((a, b) => (a.createdAt ?? now).compareTo(b.createdAt ?? now));
      return list;
    });
  }

  Future<void> send({
    required String applicationId,
    required String senderId,
    required String senderName,
    required String senderRole,
    required String text,
  }) {
    return _col(applicationId).add({
      'senderId': senderId,
      'senderName': senderName,
      'senderRole': senderRole,
      'text': text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
