import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../notifications/providers/notification_providers.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../shared/widgets/section_card.dart';
import '../../application_intake/models/application_item.dart';
import '../../application_intake/models/application_status.dart';
import '../../application_intake/providers/application_providers.dart';
import '../../application_intake/services/application_service.dart';
import '../../audit/providers/audit_providers.dart';

/// Lets the assigned staff member move the application to the next status.
class StatusUpdateCard extends ConsumerStatefulWidget {
  const StatusUpdateCard({
    super.key,
    required this.application,
    required this.staffId,
  });

  final ApplicationItem application;
  final String staffId;

  @override
  ConsumerState<StatusUpdateCard> createState() => _StatusUpdateCardState();
}

class _StatusUpdateCardState extends ConsumerState<StatusUpdateCard> {
  final _remarks = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _remarks.dispose();
    super.dispose();
  }

  void _snack(String message, {bool error = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.error : AppColors.success,
      ),
    );
  }

  Future<void> _update(ApplicationStatus next) async {
    final needsRemark =
        next == ApplicationStatus.documentsRequired ||
        next == ApplicationStatus.rejected;
    if (needsRemark && _remarks.text.trim().isEmpty) {
      _snack('Please write a short note for the customer first.');
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Mark as ${next.label}?'),
        content: const Text('The customer will see the new status.'),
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

    setState(() => _busy = true);
    try {
      await ref
          .read(applicationServiceProvider)
          .updateStatus(
            applicationId: widget.application.applicationId,
            staffId: widget.staffId,
            next: next,
            remarks: _remarks.text,
          );
      final note = _remarks.text.trim();
      await ref
          .read(auditLoggerProvider)
          .log(
            action: 'status_changed',
            details:
                '${widget.application.serviceName}: ${widget.application.status.label} -> ${next.label}',
            applicationId: widget.application.applicationId,
          );
      await ref
          .read(notificationServiceProvider)
          .send(
            userId: widget.application.customerId,
            title: 'Application ${next.label}',
            body:
                '${widget.application.serviceName}: status is now '
                '${next.label}.${note.isEmpty ? '' : ' Note: $note'}',
            applicationId: widget.application.applicationId,
          );
      _remarks.clear();
      if (mounted) _snack('Status updated to ${next.label}.', error: false);
    } on ApplicationFailure catch (e) {
      if (mounted) _snack(e.message);
    } catch (_) {
      if (mounted) _snack('Could not update the status. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = widget.application.status.staffNext;

    return SectionCard(
      title: 'Update status',
      children: [
        if (options.isEmpty)
          Text(
            'No further status changes are available for this application.',
            style: Theme.of(context).textTheme.bodyLarge,
          )
        else ...[
          TextField(
            controller: _remarks,
            maxLines: 3,
            enabled: !_busy,
            style: Theme.of(context).textTheme.bodyLarge,
            decoration: const InputDecoration(
              hintText:
                  'Note for the customer (needed for "Documents Required" '
                  'and "Rejected")',
            ),
          ),
          const SizedBox(height: AppDimensions.spaceMd),
          for (final next in options) ...[
            CustomButton(
              label: 'Mark as ${next.label}',
              icon: next.icon,
              isLoading: _busy,
              isOutlined:
                  next == ApplicationStatus.rejected ||
                  next == ApplicationStatus.documentsRequired,
              onPressed: () => _update(next),
            ),
            const SizedBox(height: AppDimensions.spaceSm),
          ],
        ],
      ],
    );
  }
}
