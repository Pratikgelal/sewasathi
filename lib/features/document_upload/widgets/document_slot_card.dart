import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/utils/helpers.dart';
import '../models/application_document.dart';

/// One required document: shows its state and the Upload / Preview /
/// Replace / Remove actions.
class DocumentSlotCard extends StatelessWidget {
  const DocumentSlotCard({
    super.key,
    required this.label,
    required this.isRequired,
    required this.document,
    required this.progress,
    required this.onUpload,
    required this.onPreview,
    required this.onRemove,
  });

  final String label;
  final bool isRequired;
  final ApplicationDocument? document;

  /// 0..1 while uploading, otherwise null.
  final double? progress;
  final VoidCallback onUpload;
  final VoidCallback onPreview;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final doc = document;
    final uploading = progress != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  doc != null
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: doc != null
                      ? AppColors.success
                      : AppColors.textSecondary,
                ),
                const SizedBox(width: AppDimensions.spaceSm),
                Expanded(
                  child: Text(label, style: theme.textTheme.titleMedium),
                ),
                if (!isRequired)
                  Text('Optional', style: theme.textTheme.bodyMedium),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceSm),
            if (uploading) ...[
              LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                color: AppColors.secondary,
                backgroundColor: AppColors.divider,
              ),
              const SizedBox(height: 4),
              Text(
                'Uploading ${((progress ?? 0) * 100).round()}%',
                style: theme.textTheme.bodyMedium,
              ),
            ] else if (doc != null) ...[
              Text(doc.fileName, style: theme.textTheme.bodyLarge),
              Text(
                Helpers.formatBytes(doc.sizeBytes),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppDimensions.spaceSm),
              Wrap(
                spacing: AppDimensions.spaceSm,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, AppDimensions.minTouchTarget),
                    ),
                    onPressed: onPreview,
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('Preview'),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, AppDimensions.minTouchTarget),
                    ),
                    onPressed: onUpload,
                    icon: const Icon(Icons.swap_horiz),
                    label: const Text('Replace'),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, AppDimensions.minTouchTarget),
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                    ),
                    onPressed: onRemove,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Remove'),
                  ),
                ],
              ),
            ] else ...[
              Text('Not uploaded yet.', style: theme.textTheme.bodyMedium),
              const SizedBox(height: AppDimensions.spaceSm),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(
                    AppDimensions.minTouchTarget,
                  ),
                ),
                onPressed: onUpload,
                icon: const Icon(Icons.upload_file),
                label: const Text('Choose file'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
