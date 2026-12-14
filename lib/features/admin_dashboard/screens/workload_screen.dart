import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../core/utils/helpers.dart';
import '../../../shared/widgets/pill_badge.dart';
import '../../auto_assignment/models/staff_workload.dart';
import '../../auto_assignment/providers/assignment_providers.dart';

/// Admin: how busy each staff member is.
class WorkloadScreen extends ConsumerStatefulWidget {
  const WorkloadScreen({super.key});

  @override
  ConsumerState<WorkloadScreen> createState() => _WorkloadScreenState();
}

class _WorkloadScreenState extends ConsumerState<WorkloadScreen> {
  bool _busy = false;

  Future<void> _recalculate() async {
    setState(() => _busy = true);
    String message;
    Color color;
    try {
      await ref.read(assignmentServiceProvider).recalculateWorkloads();
      message = 'Workloads were recalculated from the real applications.';
      color = AppColors.success;
    } catch (_) {
      message = 'Could not recalculate. Please try again.';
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
    final workloads = ref.watch(workloadsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Workload monitoring')),
      body: workloads.when(
        loading: () => const LoadingWidget(),
        error: (e, s) => AppErrorWidget(
          message: 'We could not load the workloads.',
          onRetry: () => ref.invalidate(workloadsProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.monitor_heart_outlined,
              title: 'No staff registered',
              message: 'Staff appear here after they are added.',
            );
          }
          final total = list.fold<int>(
            0,
            (sum, w) => sum + w.activeApplicationCount,
          );
          final max = list
              .map((w) => w.activeApplicationCount)
              .fold<int>(1, (a, b) => b > a ? b : a);
          final average = total / list.length;

          return ListView(
            padding: const EdgeInsets.all(AppDimensions.pagePadding),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.spaceMd),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$total',
                              style: theme.textTheme.headlineMedium,
                            ),
                            Text(
                              'Active applications',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              average.toStringAsFixed(1),
                              style: theme.textTheme.headlineMedium,
                            ),
                            Text(
                              'Average per staff',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              for (final StaffWorkload w in list) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.spaceMd),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                w.staffName,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            Text(
                              '${w.activeApplicationCount}',
                              style: theme.textTheme.titleLarge,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimensions.spaceSm),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: w.activeApplicationCount / max,
                            minHeight: 12,
                            color: AppColors.secondary,
                            backgroundColor: AppColors.divider,
                          ),
                        ),
                        const SizedBox(height: AppDimensions.spaceSm),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            PillBadge(
                              label: w.isActive ? 'Active' : 'Suspended',
                              color: w.isActive
                                  ? AppColors.success
                                  : AppColors.error,
                            ),
                            PillBadge(
                              label: w.isAvailable ? 'Available' : 'On leave',
                              color: w.isAvailable
                                  ? AppColors.secondary
                                  : AppColors.textSecondary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Last assigned: ${Helpers.formatDateTime(w.lastAssignedAt)}',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.spaceMd),
              ],
              CustomButton(
                label: 'Recalculate from applications',
                icon: Icons.calculate_outlined,
                isLoading: _busy,
                isOutlined: true,
                onPressed: _recalculate,
              ),
              const SizedBox(height: AppDimensions.spaceLg),
            ],
          );
        },
      ),
    );
  }
}
