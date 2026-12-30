import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../notifications/widgets/notification_bell.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../access_control/providers/access_providers.dart';
import '../../application_intake/models/application_status.dart';
import '../../kyc/models/kyc_submission.dart';
import '../../kyc/providers/kyc_providers.dart';
import '../../service_catalog/widgets/seed_services_button.dart';
import '../providers/admin_providers.dart';
import '../widgets/stat_card.dart';

/// Admin dashboard: key numbers and shortcuts.
class AdminHomeTab extends ConsumerWidget {
  const AdminHomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profile = ref.watch(userProfileProvider).value;
    final apps = ref.watch(allApplicationsProvider).value ?? const [];
    final kycList = ref.watch(allKycProvider).value ?? const [];
    final staff = ref.watch(staffUsersProvider).value ?? const [];
    final alerts = ref.watch(openAlertsCountProvider).value ?? 0;

    final submitted = apps.where((a) => a.status != ApplicationStatus.draft);
    final pending = apps
        .where((a) => a.status == ApplicationStatus.pendingAssignment)
        .length;
    final inProgress = apps.where((a) => a.status.isActiveWork).length;
    final completed = apps
        .where((a) => a.status == ApplicationStatus.completed)
        .length;
    final kycPending = kycList
        .where((k) => k.status == KycStatus.pending)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.appName),
        actions: const [NotificationBell()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppDimensions.pagePadding),
        children: [
          Text('Admin dashboard', style: theme.textTheme.headlineMedium),
          Text(
            'Welcome, ${profile?.fullName ?? ''}',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppDimensions.spaceMd),
          if (pending > 0 || alerts > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: AppDimensions.spaceMd),
              child: Card(
                color: AppColors.warning.withValues(alpha: 0.12),
                child: ListTile(
                  leading: const Icon(
                    Icons.notifications_active_outlined,
                    color: AppColors.warning,
                  ),
                  title: Text(
                    '$pending application(s) need a staff member',
                    style: theme.textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    'Tap to assign them now.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.adminPending),
                ),
              ),
            ),
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: AppDimensions.spaceMd,
              crossAxisSpacing: AppDimensions.spaceMd,
              mainAxisExtent: 130,
            ),
            children: [
              StatCard(
                label: 'Total applications',
                value: '${submitted.length}',
                icon: Icons.folder_copy_outlined,
                color: AppColors.primary,
                onTap: () => ref.read(adminTabProvider.notifier).set(1),
              ),
              StatCard(
                label: 'Pending assignment',
                value: '$pending',
                icon: Icons.hourglass_top,
                color: AppColors.warning,
                onTap: () => context.push(AppRoutes.adminPending),
              ),
              StatCard(
                label: 'In progress',
                value: '$inProgress',
                icon: Icons.manage_search,
                color: AppColors.secondary,
                onTap: () => ref.read(adminTabProvider.notifier).set(1),
              ),
              StatCard(
                label: 'Completed',
                value: '$completed',
                icon: Icons.task_alt,
                color: AppColors.success,
              ),
              StatCard(
                label: 'KYC to review',
                value: '$kycPending',
                icon: Icons.badge_outlined,
                color: AppColors.error,
                onTap: () => ref.read(adminTabProvider.notifier).set(3),
              ),
              StatCard(
                label: 'Staff members',
                value: '${staff.length}',
                icon: Icons.groups_outlined,
                color: AppColors.primary,
                onTap: () => ref.read(adminTabProvider.notifier).set(2),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spaceLg),
          CustomButton(
            label: 'Pending assignments',
            icon: Icons.assignment_late_outlined,
            onPressed: () => context.push(AppRoutes.adminPending),
          ),
          const SizedBox(height: AppDimensions.spaceMd),
          CustomButton(
            label: 'Workload monitoring',
            icon: Icons.monitor_heart_outlined,
            isOutlined: true,
            onPressed: () => context.push(AppRoutes.adminWorkload),
          ),
          const SizedBox(height: AppDimensions.spaceMd),
          CustomButton(
            label: 'Analytics and reports',
            icon: Icons.insights_outlined,
            isOutlined: true,
            onPressed: () => context.push(AppRoutes.adminAnalytics),
          ),
          const SizedBox(height: AppDimensions.spaceMd),
          CustomButton(
            label: 'Activity log',
            icon: Icons.history,
            isOutlined: true,
            onPressed: () => context.push(AppRoutes.adminAudit),
          ),
          const SizedBox(height: AppDimensions.spaceMd),
          CustomButton(
            label: 'Promo codes',
            icon: Icons.local_offer_outlined,
            isOutlined: true,
            onPressed: () => context.push(AppRoutes.adminPromos),
          ),
          const SizedBox(height: AppDimensions.spaceMd),
          CustomButton(
            label: 'Manage services and fees',
            icon: Icons.edit_note,
            isOutlined: true,
            onPressed: () => context.push(AppRoutes.adminCatalog),
          ),
          const SizedBox(height: AppDimensions.spaceMd),
          const SeedServicesButton(),
        ],
      ),
    );
  }
}

