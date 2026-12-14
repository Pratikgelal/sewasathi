import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../document_preview/widgets/pdf_viewer.dart';
import '../providers/payment_providers.dart';

/// US-24: the PDF payment receipt, ready at once after checkout.
/// The top-right button saves or shares the PDF (download).
class ReceiptScreen extends ConsumerWidget {
  const ReceiptScreen({super.key, required this.applicationId});

  final String applicationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(receiptBytesProvider(applicationId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment receipt'),
        actions: [
          IconButton(
            tooltip: 'Download or share',
            icon: const Icon(Icons.download_outlined, size: 28),
            onPressed: bytes.hasValue
                ? () async {
                    try {
                      await Printing.sharePdf(
                        bytes: bytes.requireValue,
                        filename: 'SewaSathi-receipt-$applicationId.pdf',
                      );
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Could not save the receipt.'),
                            backgroundColor: AppColors.error,
                          ),
                        );
                      }
                    }
                  }
                : null,
          ),
        ],
      ),
      body: bytes.when(
        loading: () =>
            const LoadingWidget(message: 'Preparing your receipt...'),
        error: (e, s) => AppErrorWidget(
          message: 'We could not prepare the receipt.',
          onRetry: () => ref.invalidate(receiptBytesProvider(applicationId)),
        ),
        data: (data) => PdfViewer(bytes: data),
      ),
    );
  }
}
