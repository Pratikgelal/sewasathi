import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_constants.dart';
import '../../document_upload/services/upload_service.dart';
import '../../document_upload/validators/file_validator.dart';
import '../models/application_item.dart';
import '../models/milestone.dart';

class DraftFormFailure implements Exception {
  const DraftFormFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Prepared form (US-18), draft upload (US-19), customer confirmation
/// (US-20) and one-click milestones (US-22).
class DraftFormService {
  DraftFormService(this._db, this._uploads);

  final FirebaseFirestore _db;
  final UploadService _uploads;

  DocumentReference<Map<String, dynamic>> _app(String id) =>
      _db.collection(AppConstants.applicationsCollection).doc(id);

  /// Staff: save the values typed for the official form.
  Future<void> savePreparedForm(
    String applicationId,
    Map<String, String> values,
  ) {
    return _app(applicationId).update({
      'preparedForm': values,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Staff: upload the prepared draft form so the customer can view it.
  /// A new draft always asks the customer to confirm again.
  Future<void> uploadDraft({
    required ApplicationItem application,
    required PickedDocument file,
  }) async {
    final check = await FileValidator.validate(file);
    if (!check.isValid) throw DraftFormFailure(check.error!);

    final path =
        'applications/${application.applicationId}/forms/'
        'draftform_${DateTime.now().millisecondsSinceEpoch}.${file.extension}';
    try {
      await _uploads.upload(
        storagePath: path,
        file: file,
        contentType: check.contentType!,
      );
      await _app(application.applicationId).update({
        'draftFormPath': path,
        'draftFormName': file.name,
        'draftFormStatus': 'awaiting_confirmation',
        'draftFormRemark': '',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      await _uploads.delete(path);
      throw const DraftFormFailure(FileValidator.uploadFailedMessage);
    }
    final old = application.draftFormPath;
    if (old != null && old.isNotEmpty) await _uploads.delete(old);
  }

  /// Customer: confirm the draft, or ask for a correction (US-20).
  Future<void> respond({
    required String applicationId,
    required bool confirm,
    String remark = '',
  }) {
    return _app(applicationId).update({
      'draftFormStatus': confirm ? 'confirmed' : 'correction_requested',
      'draftFormRemark': confirm ? '' : remark.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Staff: move the tracker forward with ONE click (US-22). The customer's
  /// tracker is a live stream, so it changes at once.
  Future<void> setMilestone(String applicationId, Milestone milestone) {
    return _app(applicationId).update({
      'milestone': milestone.id,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
