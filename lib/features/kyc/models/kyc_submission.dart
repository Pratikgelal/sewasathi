import 'package:cloud_firestore/cloud_firestore.dart';

import 'kyc_schema.dart';

enum KycStatus {
  notSubmitted('not_submitted', 'Not submitted'),
  pending('pending', 'Under review'),
  verified('verified', 'Verified'),
  rejected('rejected', 'Rejected');

  const KycStatus(this.id, this.label);

  final String id;
  final String label;

  static KycStatus fromId(String? id) {
    for (final s in KycStatus.values) {
      if (s.id == id) return s;
    }
    return KycStatus.notSubmitted;
  }
}

/// A customer's KYC, stored at kyc_submissions/{uid}.
class KycSubmission {
  const KycSubmission({
    required this.uid,
    required this.status,
    required this.fields,
    required this.documentPaths,
    this.submittedAt,
    this.reviewedAt,
    this.reviewedBy,
    this.reviewRemark,
  });

  final String uid;
  final KycStatus status;

  /// Every schema field by key (empty string when not filled).
  final Map<String, String> fields;

  /// Storage path of each document by key (empty string when missing).
  final Map<String, String> documentPaths;
  final DateTime? submittedAt;
  final DateTime? reviewedAt;
  final String? reviewedBy;
  final String? reviewRemark;

  String field(String key) => fields[key] ?? '';
  String get fullName => field('fullName');

  static KycSubmission fromMap(String uid, Map<String, dynamic> map) {
    DateTime? date(Object? v) => v is Timestamp ? v.toDate() : null;

    return KycSubmission(
      uid: uid,
      status: KycStatus.fromId(map['status'] as String?),
      fields: {
        for (final f in KycSchema.fields) f.key: (map[f.key] ?? '').toString(),
      },
      documentPaths: {
        for (final d in KycSchema.documents)
          d.key: (map['${d.key}Path'] ?? '').toString(),
      },
      submittedAt: date(map['submittedAt']),
      reviewedAt: date(map['reviewedAt']),
      reviewedBy: map['reviewedBy'] as String?,
      reviewRemark: map['reviewRemark'] as String?,
    );
  }
}
