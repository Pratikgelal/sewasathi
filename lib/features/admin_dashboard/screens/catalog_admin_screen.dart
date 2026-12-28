
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../service_catalog/providers/service_providers.dart';

/// US-27: the admin's list of all services (add, edit, switch on or off).
class CatalogAdminScreen extends ConsumerWidget {
  const CatalogAdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final servicesAsync = ref.watch(adminServicesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Manage services')),
      body: servicesAsync.when(
        loading: () => const LoadingWidget(),
        error: (e, s) => AppErrorWidget(
          message: 'We could not load the services.',
          onRetry: () => ref.invalidate(adminServicesProvider),
        ),
        data: (list) {
          return ListView(
            padding: const EdgeInsets.all(AppDimensions.pagePadding),
            children: [
              CustomButton(
                label: 'Add a new service',
                icon: Icons.add,
                onPressed: () =>
                    context.push(AppRoutes.adminServiceEdit('new')),
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              if (list.isEmpty)
                const SizedBox(
                  height: 300,
                  child: EmptyStateWidget(
                    icon: Icons.inventory_2_outlined,
                    title: 'No services yet',
                    message: 'Add your first service above.',
                  ),
                ),
              for (final s in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppDimensions.spaceMd),
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () =>
                          context.push(AppRoutes.adminServiceEdit(s.serviceId)),
                      child: Padding(
                        padding: const EdgeInsets.all(AppDimensions.spaceMd),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: AppColors.primary.withValues(
                                alpha: 0.08,
                              ),
                              child: Icon(
                                s.category.icon,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: AppDimensions.spaceMd),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.title,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  Text(
                                    '${s.category.title} - ${Helpers.formatNpr(s.totalFee)}',
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                  Text(
                                    s.isActive
                                        ? 'Visible to customers'
                                        : 'Hidden',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: s.isActive
                                          ? AppColors.success
                                          : AppColors.error,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: s.isActive,
                              activeThumbColor: AppColors.success,
                              onChanged: (value) async {
                                try {
                                  await ref
                                      .read(serviceRepositoryProvider)
                                      .setActive(s.serviceId, value);
                                } catch (_) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Could not change this service.',
                                        ),
                                        backgroundColor: AppColors.error,
                                      ),
                                    );
                                  }
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
