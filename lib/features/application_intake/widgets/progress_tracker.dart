import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/utils/helpers.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/section_card.dart';
import '../../auto_assignment/providers/assignment_providers.dart';
import '../models/application_item.dart';
import '../models/application_status.dart';
import '../models/milestone.dart';

/// US-21: the 5-stage tracker
/// Submitted -> Docs Verified -> Form Prepared -> Submitted to Office -> Completed.
/// It reads the live application, so it changes the moment staff click a
/// milestone (US-22).
class ProgressTracker extends StatelessWidget {
  const ProgressTracker({super.key, required this.application});

  final ApplicationItem application;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reached = application.stageIndex;
    final stages = Milestone.values;

    return SectionCard(
      title: 'Progress',
      children: [
        for (var i = 0; i < stages.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 44,
                  child: Column(
                    children: [
                      _Dot(
                        icon: stages[i].icon,
                        done:
                            i < reached ||
                            (i == reached && i == stages.length - 1),
                        current: i == reached && i != stages.length - 1,
                      ),
                      if (i != stages.length - 1)
                        Expanded(
                          child: Container(
                            width: 3,
                            color: i < reached
                                ? AppColors.success
                                : AppColors.divider,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppDimensions.spaceSm),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(
                      top: 6,
                      bottom: AppDimensions.spaceLg,
                    ),
                    child: Text(
                      '${i + 1}. ${stages[i].label}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: i <= reached
                            ? Theme.of(context).colorScheme.onSurface
                            : AppColors.textSecondary,
                        fontWeight: i == reached
                            ? FontWeight.w800
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (application.status == ApplicationStatus.rejected)
          const NoticeCard(
            message: 'This application was rejected.',
            icon: Icons.cancel_outlined,
            color: AppColors.error,
          ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.icon, required this.done, required this.current});

  final IconData icon;
  final bool done;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final Color color = done
        ? AppColors.success
        : (current ? AppColors.primary : AppColors.divider);

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: done || current ? color : Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
      ),
      child: Icon(
        done ? Icons.check : icon,
        size: 22,
        color: done || current ? Colors.white : AppColors.textSecondary,
      ),
    );
  }
}

/// US-34: estimated completion date on the tracker.
class EstimatedCompletionCard extends ConsumerWidget {
  const EstimatedCompletionCard({super.key, required this.application});

  final ApplicationItem application;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = application;
    if (!app.status.isActiveWork) return const SizedBox.shrink();

    final staffId = app.assignedStaffId;
    final busy = staffId == null
        ? 0
        : (ref
                  .watch(workloadByIdProvider(staffId))
                  .value
                  ?.activeApplicationCount ??
              0);

    final eta = ProcessingTimes.estimate(
      categoryId: app.categoryId,
      start: app.submittedAt ?? DateTime.now(),
      staffActiveCount: busy,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spaceMd),
      child: NoticeCard(
        message:
            'Estimated completion: ${Helpers.formatDate(eta)}. '
            'This is an estimate from typical processing times and may change.',
        icon: Icons.event_available_outlined,
        color: AppColors.secondary,
      ),
    );
  }
}
