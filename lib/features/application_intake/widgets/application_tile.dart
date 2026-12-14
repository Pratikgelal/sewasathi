import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/utils/helpers.dart';
import '../models/application_item.dart';
import '../../../shared/widgets/pill_badge.dart';
import '../models/application_status.dart';
import 'status_badge.dart';

/// One application in a list (customer, staff and admin screens).
class ApplicationTile extends StatelessWidget {
  const ApplicationTile({
    super.key,
    required this.application,
    required this.onTap,
    this.showCustomer = false,
    this.showPriority = false,
    this.showStaff = false,
    this.showActionNeeded = false,
  });

  final ApplicationItem application;
  final VoidCallback onTap;
  final bool showCustomer;
  final bool showPriority;
  final bool showStaff;

  /// Customer lists: red "Action needed" when documents were rejected.
  final bool showActionNeeded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final app = application;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(app.serviceName, style: theme.textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(app.applicationId, style: theme.textTheme.bodyMedium),
              if (showCustomer) ...[
                const SizedBox(height: 2),
                Text(
                  'Customer: ${app.customerName}',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
              if (showStaff) ...[
                const SizedBox(height: 2),
                Text(
                  app.assignedStaffName == null
                      ? 'Staff: not assigned'
                      : 'Staff: ${app.assignedStaffName}',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: AppDimensions.spaceSm),
              Wrap(
                spacing: AppDimensions.spaceSm,
                runSpacing: AppDimensions.spaceSm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusBadge(status: app.status),
                  if (showPriority) PriorityBadge(priority: app.priority),
                  if (showActionNeeded &&
                      app.status == ApplicationStatus.documentsRequired)
                    const PillBadge(
                      label: 'Action needed',
                      color: AppColors.error,
                      icon: Icons.priority_high,
                    ),
                ],
              ),
              const SizedBox(height: AppDimensions.spaceSm),
              Row(
                children: [
                  const Icon(
                    Icons.event_outlined,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      app.submittedAt != null
                          ? 'Submitted ${Helpers.formatDate(app.submittedAt)}'
                          : 'Started ${Helpers.formatDate(app.createdAt)}',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
