import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../document_upload/providers/document_providers.dart';

/// File bytes for the preview, downloaded through security rules.
final documentBytesProvider = FutureProvider.autoDispose
    .family<Uint8List, String>((ref, storagePath) {
      return ref.watch(uploadServiceProvider).download(storagePath);
    });
