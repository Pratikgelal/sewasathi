import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/utils/helpers.dart';
import '../../../shared/widgets/section_card.dart';
import '../../document_preview/screens/document_preview_screen.dart';
import '../models/application_document.dart';
import '../providers/document_providers.dart';
import 'verification_badge.dart';

/// List of an application's files with their review result.
/// Rejected files show a red badge and the staff note (US-16). When
/// [allowReupload] is true (customer, application "Documents Required"),
/// ONLY the rejected files get a Re-upload button (US-17).
class DocumentListSection extends ConsumerWidget {
  const DocumentListSection({
    super.key,
    required this.applicationId,
    this.title = 'Uploaded documents',
    this.allowReupload = false,
  });

  final String applicationId;
  final String title;
  final bool allowReupload;

  Future<void> _reupload(
    BuildContext context,
    WidgetRef ref,
    ApplicationDocument doc,
  ) async {
    final error = await ref
        .read(documentUploadControllerProvider.notifier)
        .pickAndUpload(
          applicationId: applicationId,
          slotKey: doc.slotKey,
          slotLabel: doc.slotLabel,
          existing: doc,
        );
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final docs = ref.watch(applicationDocumentsProvider(applicationId));
    final progress = ref.watch(documentUploadControllerProvider);

    return SectionCard(
      title: title,
      children: [
        docs.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, s) => Text(
            'We could not load the documents.',
            style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.error),
          ),
          data: (list) {
            if (list.isEmpty) {
              return Text(
                'No documents uploaded yet.',
                style: theme.textTheme.bodyLarge,
              );
            }
            return Column(
              children: [
                for (final doc in list)
                  Container(
                    margin: const EdgeInsets.only(
                      bottom: AppDimensions.spaceMd,
                    ),
                    padding: const EdgeInsets.all(AppDimensions.spaceMd),
                    decoration: BoxDecoration(
                      color: doc.isRejected
                          ? AppColors.error.withValues(alpha: 0.06)
                          : Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusMd,
                      ),
                      border: Border.all(
                        color: doc.isRejected
                            ? AppColors.error
                            : AppColors.divider,
                        width: doc.isRejected ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              doc.isPdf
                                  ? Icons.picture_as_pdf_outlined
                                  : Icons.image_outlined,
                              color: AppColors.primary,
                              size: 30,
                            ),
                            const SizedBox(width: AppDimensions.spaceSm),
                            Expanded(
                              child: Text(
                                doc.slotLabel,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimensions.spaceSm),
                        VerificationBadge(status: doc.verification),
                        const SizedBox(height: AppDimensions.spaceSm),
                        Text(
                          '${doc.fileName} - ${Helpers.formatBytes(doc.sizeBytes)}',
                          style: theme.textTheme.bodyMedium,
                        ),
                        if (doc.isRejected &&
                            doc.rejectionRemark.isNotEmpty) ...[
                          const SizedBox(height: AppDimensions.spaceSm),
                          Text(
                            'Staff note: ${doc.rejectionRemark}',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: AppColors.error,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                        if (progress[doc.slotKey] != null) ...[
                          const SizedBox(height: AppDimensions.spaceSm),
                          LinearProgressIndicator(
                            value: progress[doc.slotKey],
                            minHeight: 10,
                            color: AppColors.secondary,
                            backgroundColor: AppColors.divider,
                          ),
                        ],
                        const SizedBox(height: AppDimensions.spaceSm),
                        Wrap(
                          spacing: AppDimensions.spaceSm,
                          runSpacing: AppDimensions.spaceSm,
                          children: [
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(
                                  0,
                                  AppDimensions.minTouchTarget,
                                ),
                              ),
                              onPressed: () => openDocumentPreview(
                                context,
                                storagePath: doc.storagePath,
                                fileName: doc.fileName,
                              ),
                              icon: const Icon(Icons.visibility_outlined),
                              label: const Text('Preview'),
                            ),
                            if (allowReupload &&
                                doc.isRejected &&
                                progress[doc.slotKey] == null)
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(
                                    0,
                                    AppDimensions.minTouchTarget,
                                  ),
                                ),
                                onPressed: () => _reupload(context, ref, doc),
                                icon: const Icon(Icons.upload_file),
                                label: const Text('Re-upload this file'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
