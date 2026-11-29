import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../providers/preview_providers.dart';
import '../widgets/image_viewer.dart';
import '../widgets/pdf_viewer.dart';

/// Opens a stored document full-screen (US-10).
/// Opened with Navigator.push, so it works for customer, staff and admin.
Future<void> openDocumentPreview(
  BuildContext context, {
  required String storagePath,
  required String fileName,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          DocumentPreviewScreen(storagePath: storagePath, fileName: fileName),
    ),
  );
}

class DocumentPreviewScreen extends ConsumerWidget {
  const DocumentPreviewScreen({
    super.key,
    required this.storagePath,
    required this.fileName,
  });

  final String storagePath;
  final String fileName;

  bool get _isPdf => storagePath.toLowerCase().endsWith('.pdf');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(documentBytesProvider(storagePath));

    return Scaffold(
      appBar: AppBar(title: Text(fileName, overflow: TextOverflow.ellipsis)),
      body: bytes.when(
        loading: () => const LoadingWidget(message: 'Opening document...'),
        error: (e, s) => AppErrorWidget(
          message: 'We could not open this document.',
          onRetry: () => ref.invalidate(documentBytesProvider(storagePath)),
        ),
        data: (data) => _isPdf
            ? PdfViewer(bytes: data)
            : Container(
                color: AppColors.textPrimary,
                child: ImageViewer(bytes: data),
              ),
      ),
    );
  }
}
