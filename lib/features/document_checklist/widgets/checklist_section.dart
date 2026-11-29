import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../service_catalog/models/service_item.dart';
import '../providers/checklist_providers.dart';

/// "Documents you need" with tick boxes and a progress bar.
/// Ticks are saved per customer, so progress is still there next time.
class ChecklistSection extends ConsumerWidget {
  const ChecklistSection({super.key, required this.service});

  final ServiceItem service;

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    Set<String> current,
    String document,
    bool isChecked,
  ) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;

    final updated = {...current};
    isChecked ? updated.add(document) : updated.remove(document);

    try {
      await ref
          .read(checklistServiceProvider)
          .saveChecked(
            uid: uid,
            serviceId: service.serviceId,
            checked: updated,
          );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save your progress. Please try again.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final checkedAsync = ref.watch(checklistProvider(service.serviceId));
    final checked = checkedAsync.value ?? const <String>{};
    final documents = service.requiredDocuments;

    final done = documents.where(checked.contains).length;
    final progress = documents.isEmpty ? 0.0 : done / documents.length;
    final complete = documents.isNotEmpty && done == documents.length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Documents you need', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppDimensions.spaceSm),
            Text(
              'Tick each document when you have it ready.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppDimensions.spaceMd),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 12,
                backgroundColor: AppColors.divider,
                color: complete ? AppColors.success : AppColors.secondary,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSm),
            Text(
              complete
                  ? 'All $done documents are ready.'
                  : '$done of ${documents.length} documents prepared',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: complete ? AppColors.success : AppColors.textSecondary,
              ),
            ),
            if (checkedAsync.hasError) ...[
              const SizedBox(height: AppDimensions.spaceSm),
              Text(
                'Your saved progress could not be loaded.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.error,
                ),
              ),
            ],
            const SizedBox(height: AppDimensions.spaceSm),
            if (documents.isEmpty)
              Text(
                'No documents are listed for this service.',
                style: theme.textTheme.bodyLarge,
              ),
            for (final document in documents)
              CheckboxListTile(
                value: checked.contains(document),
                onChanged: (value) =>
                    _toggle(context, ref, checked, document, value ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.primary,
                title: Text(document, style: theme.textTheme.bodyLarge),
              ),
          ],
        ),
      ),
    );
  }
}
