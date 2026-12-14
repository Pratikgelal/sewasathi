import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../application_intake/models/application_status.dart';
import '../../application_intake/widgets/application_tile.dart';
import '../providers/queue_providers.dart';

/// US-12: the staff member's assigned applications in priority order,
/// with search and a status filter.
class StaffQueueScreen extends ConsumerWidget {
  const StaffQueueScreen({super.key});

  static const List<ApplicationStatus> _filters = [
    ApplicationStatus.assigned,
    ApplicationStatus.underReview,
    ApplicationStatus.documentsRequired,
    ApplicationStatus.approved,
    ApplicationStatus.rejected,
    ApplicationStatus.completed,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(filteredQueueProvider);
    final selected = ref.watch(queueStatusFilterProvider);

    Widget chip(String label, ApplicationStatus? value) {
      final isSelected = selected == value;
      return Padding(
        padding: const EdgeInsets.only(right: AppDimensions.spaceSm),
        child: ChoiceChip(
          label: Text(label),
          selected: isSelected,
          showCheckmark: false,
          onSelected: (_) =>
              ref.read(queueStatusFilterProvider.notifier).set(value),
          labelStyle: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.textPrimary,
          ),
          selectedColor: AppColors.primary,
          backgroundColor: AppColors.surface,
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spaceSm,
            vertical: AppDimensions.spaceMd,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My queue')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.pagePadding,
              AppDimensions.spaceMd,
              AppDimensions.pagePadding,
              AppDimensions.spaceSm,
            ),
            child: TextField(
              onChanged: ref.read(queueSearchProvider.notifier).set,
              style: Theme.of(context).textTheme.bodyLarge,
              decoration: const InputDecoration(
                hintText: 'Search by ID, customer or service',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.pagePadding,
            ),
            child: Row(
              children: [
                chip('All', null),
                for (final s in _filters) chip(s.label, s),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.spaceSm),
          Expanded(
            child: queue.when(
              loading: () => const LoadingWidget(),
              error: (e, s) => AppErrorWidget(
                message: 'We could not load your queue.',
                onRetry: () => ref.invalidate(staffQueueProvider),
              ),
              data: (list) {
                if (list.isEmpty) {
                  return const EmptyStateWidget(
                    icon: Icons.inbox_outlined,
                    title: 'No applications here',
                    message:
                        'Applications assigned to you will appear here, '
                        'highest priority first.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(AppDimensions.pagePadding),
                  itemCount: list.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: AppDimensions.spaceMd),
                  itemBuilder: (context, index) {
                    final app = list[index];
                    return ApplicationTile(
                      application: app,
                      showCustomer: true,
                      showPriority: true,
                      onTap: () => context.push(
                        AppRoutes.staffApplication(app.applicationId),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
