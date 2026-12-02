import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

/// A file chosen on the phone, not uploaded yet.
class PickedDocument {
  const PickedDocument({
    required this.name,
    required this.path,
    required this.sizeBytes,
  });

  final String name;
  final String path;
  final int sizeBytes;

  /// Lower-case extension without the dot, e.g. "pdf".
  String get extension {
    final dot = name.lastIndexOf('.');
    return dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  }
}

/// Picks files from the phone and talks to Firebase Storage.
/// Used by document upload (US-08) and by KYC.
class UploadService {
  UploadService(this._storage);

  final FirebaseStorage _storage;

  /// Opens the Android file picker. Returns null if the user cancels.
  /// We allow ANY type here on purpose, so that choosing a wrong file shows
  /// the validation message (US-09) instead of silently hiding the file.
  Future<PickedDocument?> pick() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
    );
    if (result == null || result.files.isEmpty) return null;
    final file = result.files.first;
    final path = file.path;
    if (path == null) return null;
    return PickedDocument(name: file.name, path: path, sizeBytes: file.size);
  }

  Future<void> upload({
    required String storagePath,
    required PickedDocument file,
    required String contentType,
    void Function(double progress)? onProgress,
  }) async {
    final task = _storage
        .ref(storagePath)
        .putFile(File(file.path), SettableMetadata(contentType: contentType));
    final sub = task.snapshotEvents.listen((snapshot) {
      if (snapshot.totalBytes > 0) {
        onProgress?.call(snapshot.bytesTransferred / snapshot.totalBytes);
      }
    });
    try {
      await task;
    } finally {
      await sub.cancel();
    }
  }

  /// Best effort: a failed delete never blocks the user.
  Future<void> delete(String storagePath) async {
    if (storagePath.isEmpty) return;
    try {
      await _storage.ref(storagePath).delete();
    } catch (_) {}
  }

  /// Downloads a file through Firebase security rules (no public link).
  Future<Uint8List> download(String storagePath) async {
    final data = await _storage.ref(storagePath).getData(10 * 1024 * 1024);
    if (data == null) throw StateError('Empty file');
    return data;
  }
}
