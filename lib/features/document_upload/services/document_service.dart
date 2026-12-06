import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_constants.dart';
import '../models/application_document.dart';

/// Firestore records for the files of one application.
class DocumentService {
  DocumentService(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _col(String applicationId) => _db
      .collection(AppConstants.applicationsCollection)
      .doc(applicationId)
      .collection(AppConstants.documentsSubcollection);

  Stream<List<ApplicationDocument>> watch(String applicationId) {
    return _col(applicationId).snapshots().map((snap) {
      final list = snap.docs
          .map((d) => ApplicationDocument.fromMap(d.data()))
          .toList();
      list.sort((a, b) => a.slotKey.compareTo(b.slotKey));
      return list;
    });
  }

  Future<void> save(String applicationId, ApplicationDocument doc) =>
      _col(applicationId).doc(doc.slotKey).set(doc.toMap());

  Future<void> remove(String applicationId, String slotKey) =>
      _col(applicationId).doc(slotKey).delete();

  /// Staff: mark ONE file Verified or Rejected (US-14, US-15).
  /// The result is saved on that file only; other files are untouched.
  Future<void> review({
    required String applicationId,
    required String slotKey,
    required bool verified,
    required String remark,
    required String staffId,
  }) {
    return _col(applicationId).doc(slotKey).update({
      'verificationStatus':
          (verified ? DocVerification.verified : DocVerification.rejected).id,
      'rejectionRemark': verified ? '' : remark.trim(),
      'reviewedBy': staffId,
      'reviewedAt': FieldValue.serverTimestamp(),
    });
  }
}
