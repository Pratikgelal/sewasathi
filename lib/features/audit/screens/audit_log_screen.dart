import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../providers/audit_providers.dart';

/// US-39: the admin reads the timestamped activity log.
class AuditLogScreen extends ConsumerStatefulWidget {
  const AuditLogScreen({super.key});

  @override
  ConsumerState<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends ConsumerState<AuditLogScreen> {
  String _query = '';

  static const Map<String, (String, IconData)> _actions = {
    'status_changed': ('Status changed', Icons.swap_horiz),
    'document_reviewed': ('Document reviewed', Icons.fact_check_outlined),
    'milestone_set': ('Tracker milestone', Icons.flag_outlined),
    'application_completed': ('Application completed', Icons.task_alt),
    'application_submitted': ('Application submitted', Icons.send),
    'application_assigned': ('Staff assigned', Icons.assignment_ind_outlined),
    'kyc_reviewed': ('KYC reviewed', Icons.badge_outlined),
    'payment_made': ('Payment made', Icons.payments_outlined),
    'service_saved': ('Service saved', Icons.edit_note),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final logs = ref.watch(auditLogsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Activity log')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppDimensions.pagePadding),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              style: theme.textTheme.bodyLarge,
              decoration: const InputDecoration(
                hintText: 'Search by person, action or application',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: logs.when(
              loading: () => const LoadingWidget(),
              error: (e, s) => AppErrorWidget(
                message: 'We could not load the activity log.',
                onRetry: () => ref.invalidate(auditLogsProvider),
              ),
              data: (all) {
                final list = all.where((e) {
                  if (_query.isEmpty) return true;
                  return '${e.actorName} ${e.action} ${e.applicationId} ${e.details}'
                      .toLowerCase()
                      .contains(_query);
                }).toList();

                if (list.isEmpty) {
                  return const EmptyStateWidget(
                    icon: Icons.history,
                    title: 'No activity yet',
                    message: 'Actions will be listed here with their time.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.pagePadding,
                    0,
                    AppDimensions.pagePadding,
                    AppDimensions.spaceXl,
                  ),
                  itemCount: list.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: AppDimensions.spaceSm),
                  itemBuilder: (context, index) {
                    final e = list[index];
                    final meta = _actions[e.action];
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          meta?.$2 ?? Icons.info_outline,
                          color: AppColors.primary,
                        ),
                        title: Text(
                          meta?.$1 ?? e.action,
                          style: theme.textTheme.titleMedium,
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (e.details.isNotEmpty)
                              Text(e.details, style: theme.textTheme.bodyLarge),
                            Text(
                              '${e.actorName} (${e.actorRole})'
                              '${e.applicationId.isEmpty ? '' : ' - ${e.applicationId}'}',
                              style: theme.textTheme.bodyMedium,
                            ),
                            Text(
                              Helpers.formatDateTime(e.createdAt),
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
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
