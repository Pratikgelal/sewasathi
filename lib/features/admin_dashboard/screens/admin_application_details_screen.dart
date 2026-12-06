import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../shared/widgets/section_card.dart';
import '../../application_intake/models/application_status.dart';
import '../../application_intake/providers/application_providers.dart';
import '../../application_intake/widgets/application_summary_cards.dart';
import '../../application_intake/widgets/progress_tracker.dart';
import '../../auto_assignment/providers/assignment_providers.dart';
import '../../document_upload/widgets/document_list_section.dart';
import '../widgets/assign_staff_sheet.dart';

/// Admin view of one application, with assign / reassign.
class AdminApplicationDetailsScreen extends ConsumerWidget {
  const AdminApplicationDetailsScreen({super.key, required this.applicationId});

  final String applicationId;

  static const Set<ApplicationStatus> _assignable = {
    ApplicationStatus.pendingAssignment,
    ApplicationStatus.assigned,
    ApplicationStatus.underReview,
    ApplicationStatus.documentsRequired,
    ApplicationStatus.approved,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appAsync = ref.watch(applicationProvider(applicationId));
    // Keeps the staff list loaded for the assignment sheet.
    ref.watch(workloadsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Application details')),
      body: appAsync.when(
        loading: () => const LoadingWidget(),
        error: (e, s) => const AppErrorWidget(
          message: 'We could not load this application.',
        ),
        data: (app) {
          if (app == null) {
            return const AppErrorWidget(message: 'Application not found.');
          }
          final canAssign = _assignable.contains(app.status);
          final hasStaff = app.assignedStaffId != null;

          return ListView(
            padding: const EdgeInsets.all(AppDimensions.pagePadding),
            children: [
              ProgressTracker(application: app),
              ApplicationSummaryCards(
                application: app,
                showCustomer: true,
                showPriority: true,
              ),
              DocumentListSection(applicationId: app.applicationId),
              SectionCard(
                title: 'Assignment',
                children: [
                  Text(
                    hasStaff
                        ? 'Currently handled by ${app.assignedStaffName}.'
                        : 'No staff member is assigned yet.',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: AppDimensions.spaceMd),
                  CustomButton(
                    label: hasStaff
                        ? 'Reassign to another staff'
                        : 'Assign staff',
                    icon: Icons.swap_horiz,
                    onPressed: canAssign
                        ? () => showAssignStaffSheet(
                            context,
                            ref,
                            applicationId: app.applicationId,
                            currentStaffId: app.assignedStaffId,
                          )
                        : null,
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
