import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_constants.dart';
import '../shared/models/audit_entry.dart';

/// US-39: a timestamped activity log of every important action.
/// Entries can be created by signed-in users but never edited or deleted;
/// only the admin can read them (see the Firestore rules).
class AuditService {
  AuditService(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection(AppConstants.auditLogsCollection);

  /// Best effort: a failed log entry never blocks the real action.
  Future<void> log({
    required String actorId,
    required String actorName,
    required String actorRole,
    required String action,
    required String details,
    String applicationId = '',
  }) async {
    try {
      await _col.add({
        'action': action,
        'actorId': actorId,
        'actorName': actorName,
        'actorRole': actorRole,
        'applicationId': applicationId,
        'details': details,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  /// Newest first, last 300 entries.
  Stream<List<AuditEntry>> watchRecent() {
    return _col.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => AuditEntry.fromMap(d.id, d.data()))
          .toList();
      final now = DateTime.now();
      list.sort((a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now));
      return list.take(300).toList();
    });
  }
}

