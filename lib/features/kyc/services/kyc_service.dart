import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_constants.dart';
import '../../document_upload/services/upload_service.dart';
import '../../document_upload/validators/file_validator.dart';
import '../models/kyc_schema.dart';
import '../models/kyc_submission.dart';

class KycFailure implements Exception {
  const KycFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

class KycService {
  KycService(this._db, this._uploads);

  final FirebaseFirestore _db;
  final UploadService _uploads;

  DocumentReference<Map<String, dynamic>> _ref(String uid) =>
      _db.collection(AppConstants.kycCollection).doc(uid);

  Stream<KycSubmission?> watch(String uid) {
    return _ref(uid).snapshots().map((snapshot) {
      final data = snapshot.data();
      return data == null ? null : KycSubmission.fromMap(uid, data);
    });
  }

  /// Admin: every KYC submission.
  Stream<List<KycSubmission>> watchAll() {
    return _db
        .collection(AppConstants.kycCollection)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => KycSubmission.fromMap(d.id, d.data()))
              .toList(),
        );
  }

  /// Uploads the newly chosen files, then saves the KYC as "pending".
  /// [existingPaths] are files uploaded earlier (kept unless replaced).
  Future<void> submit({
    required String uid,
    required Map<String, String> fields,
    required Map<String, PickedDocument> newFiles,
    required Map<String, String> existingPaths,
  }) async {
    final paths = {...existingPaths};
    final uploaded = <String>[];
    final replaced = <String>[];

    try {
      for (final entry in newFiles.entries) {
        final check = await FileValidator.validate(entry.value);
        if (!check.isValid) throw KycFailure(check.error!);

        final path =
            'kyc/$uid/${entry.key}_'
            '${DateTime.now().millisecondsSinceEpoch}.${entry.value.extension}';
        await _uploads.upload(
          storagePath: path,
          file: entry.value,
          contentType: check.contentType!,
        );
        uploaded.add(path);

        final old = paths[entry.key];
        if (old != null && old.isNotEmpty) replaced.add(old);
        paths[entry.key] = path;
      }

      final data = <String, dynamic>{
        'uid': uid,
        'status': KycStatus.pending.id,
        for (final f in KycSchema.fields) f.key: fields[f.key] ?? '',
        for (final d in KycSchema.documents) '${d.key}Path': paths[d.key] ?? '',
        'submittedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      // merge: keeps the admin's review fields untouched (security rules).
      await _ref(uid).set(data, SetOptions(merge: true));
    } on KycFailure {
      for (final p in uploaded) {
        await _uploads.delete(p);
      }
      rethrow;
    } catch (_) {
      for (final p in uploaded) {
        await _uploads.delete(p);
      }
      throw const KycFailure(
        'We could not submit your KYC. Please check your internet and try again.',
      );
    }

    for (final old in replaced) {
      await _uploads.delete(old);
    }
  }

  /// Admin: approve or reject a KYC.
  Future<void> review({
    required String uid,
    required bool approve,
    required String remark,
    required String adminUid,
  }) {
    return _ref(uid).update({
      'status': (approve ? KycStatus.verified : KycStatus.rejected).id,
      'reviewedAt': FieldValue.serverTimestamp(),
      'reviewedBy': adminUid,
      'reviewRemark': remark.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
