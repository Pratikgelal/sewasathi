import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../application_intake/providers/application_providers.dart';
import '../../customer_dashboard/providers/customer_tab_provider.dart';
import '../../document_preview/screens/document_preview_screen.dart';
import '../models/application_document.dart';
import '../providers/document_providers.dart';
import '../widgets/document_slot_card.dart';

/// Step 2 of applying: upload one file for each required document.
class DocumentUploadScreen extends ConsumerWidget {
  const DocumentUploadScreen({super.key, required this.applicationId});

  final String applicationId;

  static const String extraSlotKey = 'slot_extra';

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  Future<void> _upload(
    BuildContext context,
    WidgetRef ref,
    String slotKey,
    String label,
    ApplicationDocument? existing,
  ) async {
    final error = await ref
        .read(documentUploadControllerProvider.notifier)
        .pickAndUpload(
          applicationId: applicationId,
          slotKey: slotKey,
          slotLabel: label,
          existing: existing,
        );
    if (error != null && context.mounted) _snack(context, error);
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    ApplicationDocument doc,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove this file?'),
        content: Text('"${doc.fileName}" will be deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final error = await ref
        .read(documentUploadControllerProvider.notifier)
        .remove(applicationId: applicationId, document: doc);
    if (error != null && context.mounted) _snack(context, error);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final appAsync = ref.watch(applicationProvider(applicationId));
    final docsAsync = ref.watch(applicationDocumentsProvider(applicationId));
    final progress = ref.watch(documentUploadControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Upload documents')),
      body: appAsync.when(
        loading: () => const LoadingWidget(),
        error: (e, s) => const AppErrorWidget(
          message: 'We could not load your application.',
        ),
        data: (app) {
          if (app == null) {
            return const AppErrorWidget(message: 'Application not found.');
          }
          final docs = docsAsync.value ?? const <ApplicationDocument>[];
          ApplicationDocument? docFor(String key) =>
              docs.where((d) => d.slotKey == key).firstOrNull;

          final required = app.requiredDocuments;
          final allDone = required.isNotEmpty || docs.isNotEmpty
              ? List.generate(
                  required.length,
                  (i) => 'slot_$i',
                ).every((key) => docFor(key) != null)
              : true;
          final uploading = progress.isNotEmpty;

          return ListView(
            padding: const EdgeInsets.all(AppDimensions.pagePadding),
            children: [
              Text(app.serviceName, style: theme.textTheme.headlineMedium),
              const SizedBox(height: AppDimensions.spaceSm),
              Text(
                'Application ${app.applicationId}',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              const NoticeCard(
                message:
                    'Upload a clear PDF, JPG or PNG. '
                    'Each file can be up to 5 MB.',
                icon: Icons.upload_file,
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              for (var i = 0; i < required.length; i++) ...[
                DocumentSlotCard(
                  label: required[i],
                  isRequired: true,
                  document: docFor('slot_$i'),
                  progress: progress['slot_$i'],
                  onUpload: () => _upload(
                    context,
                    ref,
                    'slot_$i',
                    required[i],
                    docFor('slot_$i'),
                  ),
                  onPreview: () {
                    final d = docFor('slot_$i');
                    if (d == null) return;
                    openDocumentPreview(
                      context,
                      storagePath: d.storagePath,
                      fileName: d.fileName,
                    );
                  },
                  onRemove: () {
                    final d = docFor('slot_$i');
                    if (d != null) _remove(context, ref, d);
                  },
                ),
                const SizedBox(height: AppDimensions.spaceMd),
              ],
              DocumentSlotCard(
                label: 'Additional supporting document',
                isRequired: false,
                document: docFor(extraSlotKey),
                progress: progress[extraSlotKey],
                onUpload: () => _upload(
                  context,
                  ref,
                  extraSlotKey,
                  'Additional supporting document',
                  docFor(extraSlotKey),
                ),
                onPreview: () {
                  final d = docFor(extraSlotKey);
                  if (d == null) return;
                  openDocumentPreview(
                    context,
                    storagePath: d.storagePath,
                    fileName: d.fileName,
                  );
                },
                onRemove: () {
                  final d = docFor(extraSlotKey);
                  if (d != null) _remove(context, ref, d);
                },
              ),
              const SizedBox(height: AppDimensions.spaceLg),
              if (!allDone)
                const Padding(
                  padding: EdgeInsets.only(bottom: AppDimensions.spaceMd),
                  child: NoticeCard(
                    message:
                        'Please upload every required document to continue.',
                    icon: Icons.warning_amber_rounded,
                    color: AppColors.warning,
                  ),
                ),
              CustomButton(
                label: 'Continue to review',
                icon: Icons.arrow_forward,
                onPressed: (allDone && !uploading)
                    ? () => context.push(AppRoutes.applyReview(applicationId))
                    : null,
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              CustomButton(
                label: 'Save as draft and exit',
                icon: Icons.save_outlined,
                isOutlined: true,
                onPressed: uploading
                    ? null
                    : () {
                        ref.read(customerTabProvider.notifier).set(2);
                        context.go(AppRoutes.customerHome);
                      },
              ),
            ],
          );
        },
      ),
    );
  }
}
