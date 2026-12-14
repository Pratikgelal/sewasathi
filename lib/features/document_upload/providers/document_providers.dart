import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/providers/auth_providers.dart';
import '../models/application_document.dart';
import '../services/document_service.dart';
import '../services/upload_service.dart';
import '../validators/file_validator.dart';

final firebaseStorageProvider = Provider<FirebaseStorage>(
  (ref) => FirebaseStorage.instance,
);

final uploadServiceProvider = Provider<UploadService>(
  (ref) => UploadService(ref.watch(firebaseStorageProvider)),
);

final documentServiceProvider = Provider<DocumentService>(
  (ref) => DocumentService(ref.watch(firestoreProvider)),
);

/// The uploaded files of one application (live).
final applicationDocumentsProvider = StreamProvider.autoDispose
    .family<List<ApplicationDocument>, String>((ref, applicationId) {
      return ref.watch(documentServiceProvider).watch(applicationId);
    });

/// Upload progress (0..1) for each slot that is uploading right now.
/// Also holds the pick -> validate -> upload logic for US-08 / US-09.
class DocumentUploadController extends Notifier<Map<String, double>> {
  @override
  Map<String, double> build() => {};

  void _set(String slotKey, double value) => state = {...state, slotKey: value};

  void _clear(String slotKey) {
    final next = {...state};
    next.remove(slotKey);
    state = next;
  }

  /// Returns an error message to show, or null on success / cancel.
  Future<String?> pickAndUpload({
    required String applicationId,
    required String slotKey,
    required String slotLabel,
    ApplicationDocument? existing,
  }) async {
    final uploads = ref.read(uploadServiceProvider);
    final records = ref.read(documentServiceProvider);

    final picked = await uploads.pick();
    if (picked == null) return null;

    // US-09: validate first. Invalid files are never uploaded.
    final check = await FileValidator.validate(picked);
    if (!check.isValid) return check.error;

    final contentType = check.contentType!;
    final path =
        'applications/$applicationId/'
        '${slotKey}_${DateTime.now().millisecondsSinceEpoch}.${picked.extension}';

    _set(slotKey, 0);
    try {
      await uploads.upload(
        storagePath: path,
        file: picked,
        contentType: contentType,
        onProgress: (p) => _set(slotKey, p),
      );
      await records.save(
        applicationId,
        ApplicationDocument(
          slotKey: slotKey,
          slotLabel: slotLabel,
          fileName: picked.name,
          storagePath: path,
          contentType: contentType,
          sizeBytes: picked.sizeBytes,
        ),
      );
    } catch (_) {
      await uploads.delete(path);
      _clear(slotKey);
      return FileValidator.uploadFailedMessage;
    }

    // A replaced file is removed from storage after the new one is saved.
    if (existing != null) await uploads.delete(existing.storagePath);
    _clear(slotKey);
    return null;
  }

  Future<String?> remove({
    required String applicationId,
    required ApplicationDocument document,
  }) async {
    try {
      await ref
          .read(documentServiceProvider)
          .remove(applicationId, document.slotKey);
      await ref.read(uploadServiceProvider).delete(document.storagePath);
      return null;
    } catch (_) {
      return 'Could not remove the file. Please try again.';
    }
  }
}

final documentUploadControllerProvider =
    NotifierProvider<DocumentUploadController, Map<String, double>>(
      DocumentUploadController.new,
    );
