import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../notifications/widgets/notification_bell.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../access_control/providers/access_providers.dart';
import '../../application_intake/models/application_status.dart';
import '../../application_intake/widgets/application_tile.dart';
import '../../application_intake/models/application_item.dart';
import '../../auto_assignment/providers/assignment_providers.dart';
import '../../staff_queue/providers/queue_providers.dart';
import '../providers/staff_tab_provider.dart';
import '../../../core/l10n/app_l10n.dart';
import '../../settings/providers/settings_providers.dart';

/// Staff dashboard: workload, availability and the most urgent items.
class StaffHomeTab extends ConsumerWidget {
  const StaffHomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profile = ref.watch(userProfileProvider).value;
    final workload = ref.watch(myWorkloadProvider).value;
    final queue =
        ref.watch(staffQueueProvider).value ?? const <ApplicationItem>[];

    int count(ApplicationStatus s) => queue.where((a) => a.status == s).length;
    final active = queue.where((a) => a.status.isActiveWork).toList()
      ..sort(ApplicationItem.compareForQueue);

    Widget stat(String label, int value, IconData icon, Color color) {
      return Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.spaceMd),
            child: Column(
              children: [
                Icon(icon, color: color),
                const SizedBox(height: 4),
                Text('$value', style: theme.textTheme.headlineMedium),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.appName),
        actions: [
          IconButton(
            tooltip: context.tr('Dark mode'),
            icon: Icon(
              ref.watch(settingsProvider).darkMode
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
              size: 28,
            ),
            onPressed: () => ref
                .read(settingsProvider.notifier)
                .setDarkMode(!ref.read(settingsProvider).darkMode),
          ),
          const NotificationBell(),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppDimensions.pagePadding),
        children: [
          Text(
            'Hello, ${profile?.fullName ?? ''}',
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: AppDimensions.spaceMd),
          Card(
            child: SwitchListTile(
              value: workload?.isAvailable ?? false,
              activeThumbColor: AppColors.success,
              title: Text(
                'Available for new applications',
                style: theme.textTheme.titleMedium,
              ),
              subtitle: Text(
                (workload?.isAvailable ?? false)
                    ? 'You will receive new applications automatically.'
                    : 'You are on leave. No new applications will be assigned.',
                style: theme.textTheme.bodyMedium,
              ),
              onChanged: workload == null
                  ? null
                  : (value) async {
                      try {
                        await ref
                            .read(assignmentServiceProvider)
                            .setAvailability(workload.staffId, value);
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Could not change availability.'),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        }
                      }
                    },
            ),
          ),
          const SizedBox(height: AppDimensions.spaceMd),
          NoticeCard(
            message:
                'Your current workload: '
                '${workload?.activeApplicationCount ?? 0} active application(s).',
            icon: Icons.work_outline,
          ),
          const SizedBox(height: AppDimensions.spaceMd),
          Row(
            children: [
              stat(
                'Assigned',
                count(ApplicationStatus.assigned),
                Icons.assignment_ind_outlined,
                AppColors.primary,
              ),
              const SizedBox(width: AppDimensions.spaceSm),
              stat(
                'In review',
                count(ApplicationStatus.underReview),
                Icons.manage_search,
                AppColors.secondary,
              ),
              const SizedBox(width: AppDimensions.spaceSm),
              stat(
                'Waiting docs',
                count(ApplicationStatus.documentsRequired),
                Icons.report_problem_outlined,
                AppColors.error,
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spaceLg),
          Text('Most urgent', style: theme.textTheme.titleLarge),
          const SizedBox(height: AppDimensions.spaceMd),
          if (active.isEmpty)
            Text(
              'Nothing waiting for you right now.',
              style: theme.textTheme.bodyLarge,
            )
          else
            for (final app in active.take(3)) ...[
              ApplicationTile(
                application: app,
                showCustomer: true,
                showPriority: true,
                onTap: () =>
                    context.push(AppRoutes.staffApplication(app.applicationId)),
              ),
              const SizedBox(height: AppDimensions.spaceMd),
            ],
          const SizedBox(height: AppDimensions.spaceSm),
          CustomButton(
            label: 'Open my full queue',
            icon: Icons.inbox_outlined,
            onPressed: () => ref.read(staffTabProvider.notifier).set(1),
          ),
        ],
      ),
    );
  }
}
