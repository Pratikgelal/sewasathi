import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../application_intake/models/application_item.dart';
import '../../application_intake/models/application_status.dart';
import '../../application_intake/widgets/application_tile.dart';
import '../../auto_assignment/models/staff_workload.dart';
import '../../auto_assignment/providers/assignment_providers.dart';
import '../../authentication/providers/auth_providers.dart';
import '../providers/admin_providers.dart';
import '../widgets/assign_staff_sheet.dart';

/// Admin: applications that no staff member could take automatically.
class PendingAssignmentScreen extends ConsumerStatefulWidget {
  const PendingAssignmentScreen({super.key});

  @override
  ConsumerState<PendingAssignmentScreen> createState() =>
      _PendingAssignmentScreenState();
}

class _PendingAssignmentScreenState
    extends ConsumerState<PendingAssignmentScreen> {
  bool _busy = false;

  Future<void> _retryAll(List<ApplicationItem> pending) async {
    final adminUid = ref.read(authStateProvider).value?.uid ?? '';
    setState(() => _busy = true);
    var assigned = 0;
    String? error;
    try {
      for (final app in pending) {
        final result = await ref
            .read(assignmentServiceProvider)
            .retryPending(applicationId: app.applicationId, adminUid: adminUid);
        if (!result.assigned) break; // nobody available, stop trying
        assigned++;
      }
    } on AssignmentFailure catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Could not run the assignment. Please try again.';
    }
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error ??
              (assigned == 0
                  ? 'No staff member is available right now.'
                  : 'Assigned $assigned application(s) automatically.'),
        ),
        backgroundColor: error != null || assigned == 0
            ? AppColors.warning
            : AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appsAsync = ref.watch(allApplicationsProvider);
    // Keeps the staff list loaded for the assignment sheet.
    ref.watch(workloadsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pending assignment')),
      body: appsAsync.when(
        loading: () => const LoadingWidget(),
        error: (e, s) => AppErrorWidget(
          message: 'We could not load the applications.',
          onRetry: () => ref.invalidate(allApplicationsProvider),
        ),
        data: (all) {
          final pending =
              all
                  .where((a) => a.status == ApplicationStatus.pendingAssignment)
                  .toList()
                ..sort(
                  (a, b) => (a.submittedAt ?? DateTime(2000)).compareTo(
                    b.submittedAt ?? DateTime(2000),
                  ),
                );

          if (pending.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.task_alt,
              title: 'Nothing waiting',
              message: 'Every submitted application has a staff member.',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(AppDimensions.pagePadding),
            children: [
              CustomButton(
                label: 'Try automatic assignment again',
                icon: Icons.auto_fix_high,
                isLoading: _busy,
                onPressed: () => _retryAll(pending),
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              for (final app in pending) ...[
                ApplicationTile(
                  application: app,
                  showCustomer: true,
                  showPriority: true,
                  onTap: () => context.push(
                    AppRoutes.adminApplication(app.applicationId),
                  ),
                ),
                const SizedBox(height: AppDimensions.spaceSm),
                CustomButton(
                  label: 'Assign manually',
                  icon: Icons.person_add_alt_1,
                  isOutlined: true,
                  onPressed: () => showAssignStaffSheet(
                    context,
                    ref,
                    applicationId: app.applicationId,
                  ),
                ),
                const SizedBox(height: AppDimensions.spaceLg),
              ],
            ],
          );
        },
      ),
    );
  }
}
