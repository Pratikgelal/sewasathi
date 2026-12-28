import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_constants.dart';
import '../../application_intake/models/application_item.dart';
import '../models/feedback_entry.dart';

class FeedbackService {
  FeedbackService(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection(AppConstants.feedbackCollection);

  Stream<FeedbackEntry?> watchFor(String applicationId) {
    return _col.doc(applicationId).snapshots().map((s) {
      final data = s.data();
      return data == null ? null : FeedbackEntry.fromMap(data);
    });
  }

  /// Admin: all feedback.
  Stream<List<FeedbackEntry>> watchAll() {
    return _col.snapshots().map(
      (snap) => snap.docs.map((d) => FeedbackEntry.fromMap(d.data())).toList(),
    );
  }

  /// One feedback per application. It is saved against the assigned staff.
  Future<void> submit({
    required ApplicationItem application,
    required int rating,
    required String comment,
  }) {
    return _col.doc(application.applicationId).set({
      'applicationId': application.applicationId,
      'customerId': application.customerId,
      'staffId': application.assignedStaffId ?? '',
      'staffName': application.assignedStaffName ?? '',
      'rating': rating,
      'comment': comment.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
