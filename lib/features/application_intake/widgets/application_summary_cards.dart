import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/helpers.dart';
import '../../../shared/widgets/info_row.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/section_card.dart';
import '../models/application_item.dart';
import 'status_badge.dart';

/// All the details of one application, as cards. Used by the customer
/// tracking screen, the review screen, and the staff and admin screens.
class ApplicationSummaryCards extends StatelessWidget {
  const ApplicationSummaryCards({
    super.key,
    required this.application,
    this.showCustomer = false,
    this.showPriority = false,
  });

  final ApplicationItem application;
  final bool showCustomer;
  final bool showPriority;

  @override
  Widget build(BuildContext context) {
    final app = application;
    final remarks = (app.staffRemarks ?? '').trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCard(
          title: 'Application',
          children: [
            InfoRow(label: 'Application ID', value: app.applicationId),
            InfoRow(label: 'Service', value: app.serviceName),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusBadge(status: app.status),
                  if (showPriority) PriorityBadge(priority: app.priority),
                ],
              ),
            ),
            InfoRow(
              label: 'Submitted on',
              value: app.submittedAt == null
                  ? 'Not submitted yet'
                  : Helpers.formatDateTime(app.submittedAt),
            ),
            InfoRow(
              label: 'Last updated',
              value: Helpers.formatDateTime(app.updatedAt),
            ),
          ],
        ),
        if (remarks.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: NoticeCard(
              message: 'Staff note: $remarks',
              icon: Icons.sticky_note_2_outlined,
              color: AppColors.secondary,
            ),
          ),
        SectionCard(
          title: 'Handled by',
          children: [
            InfoRow(
              label: 'SewaSathi staff member',
              value: app.assignedStaffName ?? 'Not assigned yet',
            ),
            if (app.assignedStaffName != null)
              const InfoRow(label: 'Role', value: 'Service staff'),
          ],
        ),
        if (showCustomer)
          SectionCard(
            title: 'Customer',
            children: [
              InfoRow(label: 'Name', value: app.customerName),
              InfoRow(label: 'Phone', value: app.customerPhone),
              InfoRow(label: 'Email', value: app.customerEmail),
            ],
          ),
        SectionCard(
          title: 'Applicant details',
          children: [
            for (final row in app.dataRows)
              InfoRow(label: row.key, value: row.value),
          ],
        ),
        SectionCard(
          title: 'Fees',
          children: [
            InfoRow(
              label: 'Official government fee',
              value: Helpers.formatNpr(app.governmentFee),
            ),
            InfoRow(
              label: 'SewaSathi service fee',
              value: Helpers.formatNpr(app.serviceFee),
            ),
            InfoRow(
              label: 'Additional charges',
              value: Helpers.formatNpr(app.additionalCharges),
            ),
            InfoRow(
              label: 'Total estimated amount',
              value: Helpers.formatNpr(app.totalFee),
            ),
          ],
        ),
      ],
    );
  }
}
