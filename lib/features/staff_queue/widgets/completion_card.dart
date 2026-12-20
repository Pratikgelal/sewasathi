import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../shared/widgets/section_card.dart';
import '../../application_intake/models/application_item.dart';
import '../../application_intake/models/application_status.dart';
import '../../application_intake/providers/application_providers.dart';
import '../../application_intake/services/application_service.dart';
import '../../document_upload/providers/document_providers.dart';
import '../../document_upload/validators/file_validator.dart';
import '../../notifications/providers/notification_providers.dart';
import '../../audit/providers/audit_providers.dart';

/// US-30: upload the finished government certificate / confirmation slip and
/// mark the application Completed in ONE step. The customer can then open it.
/// Shown only while the application is "Approved".
class CompletionCard extends ConsumerStatefulWidget {
  const CompletionCard({
    super.key,
    required this.application,
    required this.staffId,
  });

  final ApplicationItem application;
  final String staffId;

  @override
  ConsumerState<CompletionCard> createState() => _CompletionCardState();
}

class _CompletionCardState extends ConsumerState<CompletionCard> {
  bool _busy = false;

  void _snack(String message, {bool error = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.error : AppColors.success,
      ),
    );
  }

  Future<void> _complete() async {
    final uploads = ref.read(uploadServiceProvider);
    final app = widget.application;

    final file = await uploads.pick();
    if (file == null) return;
    final check = await FileValidator.validate(file);
    if (!mounted) return;
    if (!check.isValid) {
      _snack(check.error ?? FileValidator.unsupportedMessage);
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Upload and mark Completed?'),
        content: Text(
          '"${file.name}" will be given to the customer, and the application '
          'will be marked Completed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    final path =
        'applications/${app.applicationId}/forms/'
        'final_${DateTime.now().millisecondsSinceEpoch}.${file.extension}';

    setState(() => _busy = true);
    try {
      await uploads.upload(
        storagePath: path,
        file: file,
        contentType: check.contentType!,
      );
      await ref
          .read(applicationServiceProvider)
          .updateStatus(
            applicationId: app.applicationId,
            staffId: widget.staffId,
            next: ApplicationStatus.completed,
            extra: {'finalDocumentPath': path, 'finalDocumentName': file.name},
          );
      await ref
          .read(auditLoggerProvider)
          .log(
            action: 'application_completed',
            details: '${app.serviceName} completed with final document.',
            applicationId: app.applicationId,
          );
      await ref
          .read(notificationServiceProvider)
          .send(
            userId: app.customerId,
            title: 'Your document is ready',
            body:
                '${app.serviceName} is completed. Open the application to '
                'see your finished document.',
            applicationId: app.applicationId,
          );
      if (mounted) {
        _snack(
          'Completed. The customer can open the document.',
          error: false,
        );
      }
    } on ApplicationFailure catch (e) {
      await uploads.delete(path);
      if (mounted) _snack(e.message);
    } catch (_) {
      await uploads.delete(path);
      if (mounted) _snack('Could not complete. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.application.status != ApplicationStatus.approved) {
      return const SizedBox.shrink();
    }

    return SectionCard(
      title: 'Complete the request',
      children: [
        Text(
          'Upload the final government certificate or confirmation slip '
          '(PDF, JPG or PNG, up to 5 MB). The application is marked Completed.',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 16),
        CustomButton(
          label: 'Upload and mark Completed',
          icon: Icons.task_alt,
          isLoading: _busy,
          onPressed: _complete,
        ),
      ],
    );
  }
}
