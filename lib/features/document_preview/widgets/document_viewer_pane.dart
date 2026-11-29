import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../providers/preview_providers.dart';
import 'image_viewer.dart';
import 'pdf_viewer.dart';

/// A viewer that can sit inside any layout (used for the split screen).
/// Loads the file through security rules and shows an image or a PDF.
class DocumentViewerPane extends ConsumerWidget {
  const DocumentViewerPane({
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

    return Container(
      color: AppColors.textPrimary,
      child: bytes.when(
        loading: () => const ColoredBox(
          color: AppColors.background,
          child: LoadingWidget(message: 'Opening document...'),
        ),
        error: (e, s) => ColoredBox(
          color: AppColors.background,
          child: AppErrorWidget(
            message: 'We could not open this document.',
            onRetry: () => ref.invalidate(documentBytesProvider(storagePath)),
          ),
        ),
        data: (data) =>
            _isPdf ? PdfViewer(bytes: data) : ImageViewer(bytes: data),
      ),
    );
  }
}
