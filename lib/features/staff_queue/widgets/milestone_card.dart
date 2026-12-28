<<<<<<< Updated upstream
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../shared/widgets/section_card.dart';
import '../../application_intake/models/application_item.dart';
import '../../application_intake/models/milestone.dart';
import '../../application_intake/providers/application_providers.dart';

/// US-22: move the customer's tracker forward with ONE click.
class MilestoneCard extends ConsumerStatefulWidget {
  const MilestoneCard({
    super.key,
    required this.application,
    required this.allDocsVerified,
  });

  final ApplicationItem application;
  final bool allDocsVerified;

  @override
  ConsumerState<MilestoneCard> createState() => _MilestoneCardState();
}

class _MilestoneCardState extends ConsumerState<MilestoneCard> {
  bool _busy = false;

  Future<void> _set(Milestone next) async {
    setState(() => _busy = true);
    String message;
    Color color;
    try {
      await ref
          .read(draftFormServiceProvider)
          .setMilestone(widget.application.applicationId, next);
      message = 'Tracker updated: ${next.label}.';
      color = AppColors.success;
    } catch (_) {
      message = 'Could not update the tracker. Please try again.';
      color = AppColors.error;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final app = widget.application;
    final current = Milestone.fromId(app.milestone);
    final next = current.next;

    String? blocker;
    if (next == Milestone.docsVerified && !widget.allDocsVerified) {
      blocker = 'Verify every required document first.';
    } else if (next == Milestone.formPrepared && !app.hasDraftForm) {
      blocker = 'Upload the prepared draft form first.';
    } else if (next == Milestone.submittedToOffice &&
        app.draftFormStatus != 'confirmed') {
      blocker = 'Wait until the customer confirms the draft form.';
    }

    return SectionCard(
      title: 'Tracker milestone',
      children: [
        Text(
          'Current stage: ${current.label}',
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: AppDimensions.spaceMd),
        if (!app.status.isActiveWork)
          Text(
            'This application is not in progress.',
            style: theme.textTheme.bodyMedium,
          )
        else if (next == null)
          Text(
            'Last step: mark the application "Completed" under Update status.',
            style: theme.textTheme.bodyMedium,
          )
        else ...[
          if (blocker != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppDimensions.spaceSm),
              child: Text(
                blocker,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.warning,
                ),
              ),
            ),
          CustomButton(
            label: 'Mark as ${next.label}',
            icon: next.icon,
            isLoading: _busy,
            onPressed: blocker == null ? () => _set(next) : null,
          ),
        ],
      ],
    );
  }
}
=======
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../notifications/providers/notification_providers.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../shared/widgets/section_card.dart';
import '../../application_intake/models/application_item.dart';
import '../../application_intake/models/milestone.dart';
import '../../application_intake/providers/application_providers.dart';
import '../../audit/providers/audit_providers.dart';

/// US-22: move the customer's tracker forward with ONE click.
class MilestoneCard extends ConsumerStatefulWidget {
  const MilestoneCard({
    super.key,
    required this.application,
    required this.allDocsVerified,
  });

  final ApplicationItem application;
  final bool allDocsVerified;

  @override
  ConsumerState<MilestoneCard> createState() => _MilestoneCardState();
}

class _MilestoneCardState extends ConsumerState<MilestoneCard> {
  bool _busy = false;

  Future<void> _set(Milestone next) async {
    setState(() => _busy = true);
    String message;
    Color color;
    try {
      await ref
          .read(draftFormServiceProvider)
          .setMilestone(widget.application.applicationId, next);
      await ref
          .read(auditLoggerProvider)
          .log(
            action: 'milestone_set',
            details: '${widget.application.serviceName}: ${next.label}',
            applicationId: widget.application.applicationId,
          );
      await ref
          .read(notificationServiceProvider)
          .send(
            userId: widget.application.customerId,
            title: 'Progress update',
            body: '${widget.application.serviceName}: ${next.label}.',
            applicationId: widget.application.applicationId,
          );
      message = 'Tracker updated: ${next.label}.';
      color = AppColors.success;
    } catch (_) {
      message = 'Could not update the tracker. Please try again.';
      color = AppColors.error;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final app = widget.application;
    final current = Milestone.fromId(app.milestone);
    final next = current.next;

    String? blocker;
    if (next == Milestone.docsVerified && !widget.allDocsVerified) {
      blocker = 'Verify every required document first.';
    } else if (next == Milestone.formPrepared && !app.hasDraftForm) {
      blocker = 'Upload the prepared draft form first.';
    } else if (next == Milestone.submittedToOffice &&
        app.draftFormStatus != 'confirmed') {
      blocker = 'Wait until the customer confirms the draft form.';
    } else if (next == Milestone.submittedToOffice && !app.isPaid) {
      blocker = 'The customer has not paid yet.';
    }

    return SectionCard(
      title: 'Tracker milestone',
      children: [
        Text(
          'Current stage: ${current.label}',
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: AppDimensions.spaceMd),
        if (!app.status.isActiveWork)
          Text(
            'This application is not in progress.',
            style: theme.textTheme.bodyMedium,
          )
        else if (next == null)
          Text(
            'Last step: mark the application "Completed" under Update status.',
            style: theme.textTheme.bodyMedium,
          )
        else ...[
          if (blocker != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppDimensions.spaceSm),
              child: Text(
                blocker,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.warning,
                ),
              ),
            ),
          CustomButton(
            label: 'Mark as ${next.label}',
            icon: next.icon,
            isLoading: _busy,
            onPressed: blocker == null ? () => _set(next) : null,
          ),
        ],
      ],
    );
  }
}
>>>>>>> Stashed changes
