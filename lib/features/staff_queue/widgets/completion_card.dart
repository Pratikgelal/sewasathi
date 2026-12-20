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

  }
}