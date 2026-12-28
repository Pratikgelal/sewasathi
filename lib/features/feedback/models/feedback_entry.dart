import 'package:cloud_firestore/cloud_firestore.dart';

/// A customer's rating of the staff member, at feedback/{applicationId}.
class FeedbackEntry {
  const FeedbackEntry({
    required this.applicationId,
    required this.customerId,
    required this.staffId,
    required this.staffName,
    required this.rating,
    required this.comment,
    this.createdAt,
  });

  final String applicationId;
  final String customerId;
  final String staffId;
  final String staffName;
  final int rating;
  final String comment;
  final DateTime? createdAt;

  static FeedbackEntry fromMap(Map<String, dynamic> m) {
    final created = m['createdAt'];
    return FeedbackEntry(
      applicationId: m['applicationId'] as String? ?? '',
      customerId: m['customerId'] as String? ?? '',
      staffId: m['staffId'] as String? ?? '',
      staffName: m['staffName'] as String? ?? '',
      rating: (m['rating'] as num?)?.toInt() ?? 0,
      comment: m['comment'] as String? ?? '',
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}
