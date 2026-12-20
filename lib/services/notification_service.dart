import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_constants.dart';
import '../shared/models/app_notification.dart';

/// US-25: in-app notifications.
///
/// EMAIL notifications are NOT included: sending email needs a server
/// (Cloud Functions, Blaze plan). In production a Cloud Function would
/// listen to this collection and send the email.
class NotificationService {
  NotificationService(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection(AppConstants.notificationsCollection);

  /// The data of one notification. Also used inside Firestore transactions.
  static Map<String, dynamic> payload({
    required String userId,
    required String title,
    required String body,
    required String applicationId,
    String type = 'status',
  }) => {
    'userId': userId,
    'title': title,
    'body': body,
    'applicationId': applicationId,
    'type': type,
    'read': false,
    'createdAt': FieldValue.serverTimestamp(),
  };

  /// Best effort: a failed notification never blocks the main action.
  Future<void> send({
    required String userId,
    required String title,
    required String body,
    required String applicationId,
    String type = 'status',
  }) async {
    if (userId.isEmpty) return;
    try {
      await _col.add(
        payload(
          userId: userId,
          title: title,
          body: body,
          applicationId: applicationId,
          type: type,
        ),
      );
    } catch (_) {}
  }

  Stream<List<AppNotification>> watch(String uid) {
    return _col.where('userId', isEqualTo: uid).snapshots().map((snap) {
      final list = snap.docs
          .map((d) => AppNotification.fromMap(d.id, d.data()))
          .toList();
      list.sort(
        (a, b) => (b.createdAt ?? DateTime.now()).compareTo(
          a.createdAt ?? DateTime.now(),
        ),
      );
      return list.take(100).toList();
    });
  }

  Future<void> markRead(String id) => _col.doc(id).update({'read': true});

  Future<void> markAllRead(Iterable<String> ids) async {
    final batch = _db.batch();
    for (final id in ids) {
      batch.update(_col.doc(id), {'read': true});
    }
    await batch.commit();
  }
}
