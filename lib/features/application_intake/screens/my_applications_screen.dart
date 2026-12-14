import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../customer_dashboard/providers/customer_tab_provider.dart';
import '../models/application_status.dart';
import '../providers/application_providers.dart';
import '../widgets/application_tile.dart';

/// The customer's "Applications" tab.
class MyApplicationsScreen extends ConsumerWidget {
  const MyApplicationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appsAsync = ref.watch(myApplicationsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My applications')),
      body: appsAsync.when(
        loading: () => const LoadingWidget(),
        error: (e, s) => AppErrorWidget(
          message: 'We could not load your applications.',
          onRetry: () => ref.invalidate(myApplicationsProvider),
        ),
        data: (apps) {
          if (apps.isEmpty) {
            return EmptyStateWidget(
              icon: Icons.folder_open_outlined,
              title: 'No applications yet',
              message: 'Choose a service to start your first application.',
              actionLabel: 'Browse services',
              onAction: () => ref.read(customerTabProvider.notifier).set(1),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppDimensions.pagePadding),
            itemCount: apps.length,
            separatorBuilder: (context, index) =>
                const SizedBox(height: AppDimensions.spaceMd),
            itemBuilder: (context, index) {
              final app = apps[index];
              return ApplicationTile(
                application: app,
                showActionNeeded: true,
                onTap: () => app.status == ApplicationStatus.draft
                    ? context.push(AppRoutes.applyForm(app.applicationId))
                    : context.push(
                        AppRoutes.applicationTracking(app.applicationId),
                      ),
              );
            },
          );
        },
      ),
    );
  }
}
