import 'dart:io';
import 'dart:typed_data';

import '../../../core/constants/app_constants.dart';
import '../services/upload_service.dart';

/// Result of checking a file before upload.
class FileCheck {
  const FileCheck.ok(this.contentType) : error = null;
  const FileCheck.error(this.error) : contentType = null;

  final String? error;

  /// 'application/pdf', 'image/jpeg' or 'image/png' when valid.
  final String? contentType;

  bool get isValid => error == null;
}

/// US-09: validates a file BEFORE anything is uploaded.
/// Checks the extension, the size and the real file content (the first
/// bytes), so a renamed file such as virus.exe -> virus.pdf is rejected.
class FileValidator {
  FileValidator._();

  static const Set<String> allowedExtensions = {'pdf', 'jpg', 'jpeg', 'png'};

  static const String unsupportedMessage =
      'Unsupported file format. Please upload PDF, JPG or PNG.';
  static const String tooLargeMessage =
      'File exceeds the maximum size of 5 MB.';
  static const String emptyMessage =
      'This file is empty. Please choose another.';
  static const String uploadFailedMessage =
      'File could not be uploaded. Please try again.';

  static Future<FileCheck> validate(PickedDocument file) async {
    if (!allowedExtensions.contains(file.extension)) {
      return const FileCheck.error(unsupportedMessage);
    }
    if (file.sizeBytes <= 0) return const FileCheck.error(emptyMessage);
    if (file.sizeBytes > AppConstants.maxFileSizeBytes) {
      return const FileCheck.error(tooLargeMessage);
    }

    final header = await _readHeader(file.path);
    final type = _typeFromHeader(header);
    if (type == null || !_extensionMatches(file.extension, type)) {
      return const FileCheck.error(unsupportedMessage);
    }
    return FileCheck.ok(type);
  }

  static Future<Uint8List> _readHeader(String path) async {
    try {
      final builder = BytesBuilder();
      await for (final chunk in File(path).openRead(0, 12)) {
        builder.add(chunk);
      }
      return builder.toBytes();
    } catch (_) {
      return Uint8List(0);
    }
  }

  static String? _typeFromHeader(Uint8List b) {
    if (b.length >= 4 &&
        b[0] == 0x25 &&
        b[1] == 0x50 &&
        b[2] == 0x44 &&
        b[3] == 0x46) {
      return 'application/pdf'; // %PDF
    }
    if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (b.length >= 8 &&
        b[0] == 0x89 &&
        b[1] == 0x50 &&
        b[2] == 0x4E &&
        b[3] == 0x47 &&
        b[4] == 0x0D &&
        b[5] == 0x0A &&
        b[6] == 0x1A &&
        b[7] == 0x0A) {
      return 'image/png';
    }
    return null;
  }

  static bool _extensionMatches(String ext, String type) {
    switch (type) {
      case 'application/pdf':
        return ext == 'pdf';
      case 'image/jpeg':
        return ext == 'jpg' || ext == 'jpeg';
      case 'image/png':
        return ext == 'png';
      default:
        return false;
    }
  }
}
