import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../notifications/providers/notification_providers.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/section_card.dart';
import '../../document_preview/screens/document_preview_screen.dart';
import '../models/application_item.dart';
import '../providers/application_providers.dart';

/// US-20: the customer previews the prepared draft form and either
/// confirms it or asks for a correction.
class DraftFormCard extends ConsumerStatefulWidget {
  const DraftFormCard({super.key, required this.application});

  final ApplicationItem application;

  @override
  ConsumerState<DraftFormCard> createState() => _DraftFormCardState();
}

class _DraftFormCardState extends ConsumerState<DraftFormCard> {
  bool _busy = false;

  void _snack(String message, {bool error = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.error : AppColors.success,
      ),
    );
  }

  Future<void> _respond({required bool confirm}) async {
    var remark = '';
    if (!confirm) {
      final controller = TextEditingController();
      final text = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('What should be corrected?'),
          content: TextField(
            controller: controller,
            maxLines: 3,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'e.g. My father\'s name is spelled wrongly',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (controller.text.trim().isEmpty) return;
                Navigator.of(ctx).pop(controller.text.trim());
              },
              child: const Text('Send'),
            ),
          ],
        ),
      );
      controller.dispose();
      if (text == null) return;
      remark = text;
    }

    setState(() => _busy = true);
    try {
      await ref
          .read(draftFormServiceProvider)
          .respond(
            applicationId: widget.application.applicationId,
            confirm: confirm,
            remark: remark,
          );
      final staffId = widget.application.assignedStaffId;
      if (staffId != null) {
        await ref
            .read(notificationServiceProvider)
            .send(
              userId: staffId,
              title: confirm ? 'Form confirmed' : 'Correction requested',
              body: confirm
                  ? 'The customer confirmed the draft form for '
                        '${widget.application.applicationId}.'
                  : 'Correction requested for '
                        '${widget.application.applicationId}: $remark',
              applicationId: widget.application.applicationId,
            );
      }
      if (mounted) {
        _snack(
          confirm
              ? 'Thank you. Your form is confirmed.'
              : 'Your correction request was sent.',
          error: false,
        );
      }
    } catch (_) {
      if (mounted) _snack('Could not send your answer. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.application;
    if (!app.hasDraftForm || app.draftFormStatus == 'none') {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final status = app.draftFormStatus;

    return SectionCard(
      title: 'Your prepared form',
      children: [
        if (status == 'awaiting_confirmation')
          Text(
            'We prepared your form. Please open it and check that your name, '
            'dates and numbers are spelled correctly.',
            style: theme.textTheme.bodyLarge,
          ),
        if (status == 'confirmed')
          const NoticeCard(
            message: 'You confirmed this form. Thank you.',
            icon: Icons.verified,
            color: AppColors.success,
          ),
        if (status == 'correction_requested')
          NoticeCard(
            message:
                'You asked for a correction: ${app.draftFormRemark}. '
                'Our staff will upload a new version.',
            icon: Icons.edit_note,
            color: AppColors.warning,
          ),
        const SizedBox(height: AppDimensions.spaceMd),
        CustomButton(
          label: 'Open form',
          icon: Icons.visibility_outlined,
          isOutlined: true,
          onPressed: () => openDocumentPreview(
            context,
            storagePath: app.draftFormPath ?? '',
            fileName: app.draftFormName ?? 'Prepared form',
          ),
        ),
        if (status == 'awaiting_confirmation') ...[
          const SizedBox(height: AppDimensions.spaceSm),
          CustomButton(
            label: 'Everything is correct',
            icon: Icons.check_circle_outline,
            isLoading: _busy,
            onPressed: () => _respond(confirm: true),
          ),
          const SizedBox(height: AppDimensions.spaceSm),
          CustomButton(
            label: 'Request a correction',
            icon: Icons.edit_outlined,
            isOutlined: true,
            onPressed: _busy ? null : () => _respond(confirm: false),
          ),
        ],
      ],
    );
  }
}
