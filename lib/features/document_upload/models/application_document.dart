import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

/// Review state of ONE uploaded file (US-14).
enum DocVerification {
  pending(
    'pending',
    'Waiting for review',
    Icons.hourglass_empty,
    AppColors.textSecondary,
  ),
  verified('verified', 'Verified', Icons.verified, AppColors.success),
  rejected('rejected', 'Rejected', Icons.cancel, AppColors.error);

  const DocVerification(this.id, this.label, this.icon, this.color);

  final String id;
  final String label;
  final IconData icon;
  final Color color;

  static DocVerification fromId(String? id) {
    for (final v in DocVerification.values) {
      if (v.id == id) return v;
    }
    return DocVerification.pending;
  }
}

/// One uploaded file, stored at applications/{appId}/documents/{slotKey}.
/// The file itself lives in Firebase Storage at [storagePath].
class ApplicationDocument {
  const ApplicationDocument({
    required this.slotKey,
    required this.slotLabel,
    required this.fileName,
    required this.storagePath,
    required this.contentType,
    required this.sizeBytes,
    this.verification = DocVerification.pending,
    this.rejectionRemark = '',
    this.uploadedAt,
  });

  final String slotKey;
  final String slotLabel;
  final String fileName;
  final String storagePath;
  final String contentType;
  final int sizeBytes;
  final DocVerification verification;

  /// Staff's reason when [verification] is rejected (US-15).
  final String rejectionRemark;
  final DateTime? uploadedAt;

  bool get isPdf => contentType == 'application/pdf';
  bool get isRejected => verification == DocVerification.rejected;
  bool get isVerified => verification == DocVerification.verified;

  /// Written by the CUSTOMER on upload / re-upload. A new file always starts
  /// as "pending", with the old review cleared.
  Map<String, dynamic> toMap() => {
    'slotKey': slotKey,
    'slotLabel': slotLabel,
    'fileName': fileName,
    'storagePath': storagePath,
    'contentType': contentType,
    'sizeBytes': sizeBytes,
    'uploadedAt': FieldValue.serverTimestamp(),
    'verificationStatus': DocVerification.pending.id,
    'rejectionRemark': '',
    'reviewedBy': null,
    'reviewedAt': null,
  };

  static ApplicationDocument fromMap(Map<String, dynamic> map) {
    final uploaded = map['uploadedAt'];
    return ApplicationDocument(
      slotKey: map['slotKey'] as String? ?? '',
      slotLabel: map['slotLabel'] as String? ?? '',
      fileName: map['fileName'] as String? ?? '',
      storagePath: map['storagePath'] as String? ?? '',
      contentType: map['contentType'] as String? ?? '',
      sizeBytes: (map['sizeBytes'] as num?)?.toInt() ?? 0,
      verification: DocVerification.fromId(
        map['verificationStatus'] as String?,
      ),
      rejectionRemark: map['rejectionRemark'] as String? ?? '',
      uploadedAt: uploaded is Timestamp ? uploaded.toDate() : null,
    );
  }
}
