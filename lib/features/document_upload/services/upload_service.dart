import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';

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

/// Picks files from the phone and stores them.
///
/// NO FIREBASE STORAGE (it needs the paid Blaze plan). Instead every file is
/// cut into pieces of 750 KB and saved in Firestore:
///   file_blobs/{fileId}             -> details (size, type, owner)
///   file_blobs/{fileId}/chunks/{n}  -> the bytes of piece n
/// {fileId} is the old storage path with "/" replaced by "__".
/// Access is protected by Firestore security rules.
///
/// Used by document upload, KYC and draft forms. To go back to Firebase
/// Storage later (Blaze plan), only THIS file has to change.
class UploadService {
  UploadService(this._db);

  final FirebaseFirestore _db;

  static const int _chunkSize = 750 * 1000;

  CollectionReference<Map<String, dynamic>> get _blobs =>
      _db.collection('file_blobs');

  static String _idFor(String path) => path.replaceAll('/', '__');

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

  /// Which feature a path belongs to, so the security rules can check it.
  Map<String, dynamic> _describe(String path) {
    final parts = path.split('/');
    if (parts.length >= 2 && parts[0] == 'kyc') {
      return {'kind': 'kyc', 'applicationId': '', 'ownerId': parts[1]};
    }
    if (parts.length >= 3 && parts[0] == 'applications') {
      final isForm = parts.length >= 4 && parts[2] == 'forms';
      return {
        'kind': isForm ? 'form' : 'application',
        'applicationId': parts[1],
        'ownerId': '',
      };
    }
    throw ArgumentError('Unknown file path: $path');
  }

  Future<void> upload({
    required String storagePath,
    required PickedDocument file,
    required String contentType,
    void Function(double progress)? onProgress,
  }) async {
    final bytes = await File(file.path).readAsBytes();
    final chunkCount = (bytes.length / _chunkSize).ceil();
    final meta = _blobs.doc(_idFor(storagePath));

    // The details document goes first: the chunk rules look it up.
    await meta.set({
      ..._describe(storagePath),
      'sizeBytes': bytes.length,
      'chunkCount': chunkCount,
      'contentType': contentType,
    });

    for (var i = 0; i < chunkCount; i++) {
      final start = i * _chunkSize;
      final end = (start + _chunkSize > bytes.length)
          ? bytes.length
          : start + _chunkSize;
      await meta.collection('chunks').doc('$i').set({
        'index': i,
        'data': Blob(Uint8List.sublistView(bytes, start, end)),
      });
      onProgress?.call((i + 1) / chunkCount);
    }
  }

  /// Best effort: a failed delete never blocks the user.
  Future<void> delete(String storagePath) async {
    if (storagePath.isEmpty) return;
    try {
      final meta = _blobs.doc(_idFor(storagePath));
      final chunks = await meta.collection('chunks').get();
      for (final chunk in chunks.docs) {
        await chunk.reference.delete();
      }
      await meta.delete();
    } catch (_) {}
  }

  /// Reads a file back (through the security rules) for the preview.
  Future<Uint8List> download(String storagePath) async {
    final meta = _blobs.doc(_idFor(storagePath));
    final info = await meta.get();
    final data = info.data();
    if (data == null) throw StateError('File not found');
    final expected = (data['chunkCount'] as num?)?.toInt() ?? 0;

    final chunks = await meta.collection('chunks').orderBy('index').get();
    if (chunks.docs.length != expected || expected == 0) {
      throw StateError('File is incomplete');
    }

    final builder = BytesBuilder(copy: false);
    for (final doc in chunks.docs) {
      final blob = doc.data()['data'];
      if (blob is! Blob) throw StateError('Bad file piece');
      builder.add(blob.bytes);
    }
    return builder.toBytes();
  }
}
