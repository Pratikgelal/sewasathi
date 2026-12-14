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
import '../providers/admin_providers.dart';

/// Admin: every submitted application, with search and status filter.
class AllApplicationsScreen extends ConsumerStatefulWidget {
  const AllApplicationsScreen({super.key});

  @override
  ConsumerState<AllApplicationsScreen> createState() =>
      _AllApplicationsScreenState();
}

class _AllApplicationsScreenState extends ConsumerState<AllApplicationsScreen> {
  String _query = '';
  ApplicationStatus? _status;

  Widget _chip(String label, ApplicationStatus? value) {
    final selected = _status == value;
    return Padding(
      padding: const EdgeInsets.only(right: AppDimensions.spaceSm),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => setState(() => _status = value),
        labelStyle: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: selected ? Colors.white : AppColors.textPrimary,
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

  @override
  Widget build(BuildContext context) {
    final appsAsync = ref.watch(allApplicationsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('All applications')),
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
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              style: Theme.of(context).textTheme.bodyLarge,
              decoration: const InputDecoration(
                hintText: 'Search by ID, customer, service or staff',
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
                _chip('All', null),
                for (final s in ApplicationStatus.values)
                  if (s != ApplicationStatus.draft) _chip(s.label, s),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.spaceSm),
          Expanded(
            child: appsAsync.when(
              loading: () => const LoadingWidget(),
              error: (e, s) => AppErrorWidget(
                message: 'We could not load the applications.',
                onRetry: () => ref.invalidate(allApplicationsProvider),
              ),
              data: (all) {
                final list = all.where((a) {
                  if (a.status == ApplicationStatus.draft) return false;
                  if (_status != null && a.status != _status) return false;
                  if (_query.isEmpty) return true;
                  final text =
                      '${a.applicationId} ${a.customerName} '
                              '${a.serviceName} ${a.assignedStaffName ?? ''}'
                          .toLowerCase();
                  return text.contains(_query);
                }).toList();

                if (list.isEmpty) {
                  return const EmptyStateWidget(
                    icon: Icons.folder_off_outlined,
                    title: 'No applications found',
                    message: 'Submitted applications will appear here.',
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
                      showStaff: true,
                      onTap: () => context.push(
                        AppRoutes.adminApplication(app.applicationId),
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
