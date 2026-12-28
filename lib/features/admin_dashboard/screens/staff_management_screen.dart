
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../shared/widgets/pill_badge.dart';
import '../../auto_assignment/models/staff_workload.dart';
import '../../auto_assignment/providers/assignment_providers.dart';
import '../../authentication/models/app_user.dart';
import '../providers/admin_providers.dart';

/// Admin: staff accounts, suspend / re-activate, workload.
class StaffManagementScreen extends ConsumerWidget {
  const StaffManagementScreen({super.key});

  Future<void> _toggleActive(
    BuildContext context,
    WidgetRef ref,
    AppUser staff,
    bool active,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(active ? 'Re-activate account?' : 'Suspend account?'),
        content: Text(
          active
              ? '${staff.fullName} will be able to sign in and receive work.'
              : '${staff.fullName} is blocked from signing in at once and '
                    'gets no new applications. Reassign their open applications.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(active ? 'Re-activate' : 'Suspend'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ref.read(adminServiceProvider).setStaffActive(staff.uid, active);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not change the account. Please try again.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final staffAsync = ref.watch(staffUsersProvider);
    final workloads = {
      for (final w
          in ref.watch(workloadsProvider).value ?? const <StaffWorkload>[])
        w.staffId: w,
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Staff management'),
        actions: [
          IconButton(
            tooltip: 'Workload monitoring',
            icon: const Icon(Icons.monitor_heart_outlined),
            onPressed: () => context.push(AppRoutes.adminWorkload),
          ),
        ],
      ),
      body: staffAsync.when(
        loading: () => const LoadingWidget(),
        error: (e, s) => AppErrorWidget(
          message: 'We could not load the staff list.',
          onRetry: () => ref.invalidate(staffUsersProvider),
        ),
        data: (staff) {
          if (staff.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.badge_outlined,
              title: 'No staff yet',
              message:
                  'Open the Customers tab, choose a person and tap '
                  '"Make staff member".',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppDimensions.pagePadding),
            itemCount: staff.length,
            separatorBuilder: (context, index) =>
                const SizedBox(height: AppDimensions.spaceMd),
            itemBuilder: (context, index) {
              final user = staff[index];
              final w = workloads[user.uid];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.spaceMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: AppColors.primary,
                            child: Icon(
                              Icons.badge_outlined,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: AppDimensions.spaceMd),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.fullName,
                                  style: theme.textTheme.titleMedium,
                                ),
                                Text(
                                  user.email,
                                  style: theme.textTheme.bodyMedium,
                                ),
                                Text(
                                  user.phoneNumber,
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.spaceSm),
                      Wrap(
                        spacing: AppDimensions.spaceSm,
                        runSpacing: AppDimensions.spaceSm,
                        children: [
                          PillBadge(
                            label: user.isActive
                                ? 'Active account'
                                : 'Suspended',
                            color: user.isActive
                                ? AppColors.success
                                : AppColors.error,
                          ),
                          if (w == null)
                            const PillBadge(
                              label: 'Not in workload system yet',
                              color: AppColors.warning,
                            )
                          else ...[
                            PillBadge(
                              label: w.isAvailable ? 'Available' : 'On leave',
                              color: w.isAvailable
                                  ? AppColors.secondary
                                  : AppColors.textSecondary,
                            ),
                            PillBadge(
                              label: '${w.activeApplicationCount} active',
                              color: AppColors.primary,
                              icon: Icons.work_outline,
                            ),
                          ],
                        ],
                      ),
                      if (w == null)
                        TextButton.icon(
                          onPressed: () => ref
                              .read(assignmentServiceProvider)
                              .registerStaff(
                                staffId: user.uid,
                                staffName: user.fullName,
                              ),
                          icon: const Icon(Icons.add_circle_outline),
                          label: const Text('Add to workload system'),
                        ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: user.isActive,
                        activeThumbColor: AppColors.success,
                        title: Text(
                          'Account active',
                          style: theme.textTheme.bodyLarge,
                        ),
                        onChanged: (v) => _toggleActive(context, ref, user, v),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
