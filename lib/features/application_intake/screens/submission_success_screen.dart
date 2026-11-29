import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../customer_dashboard/providers/customer_tab_provider.dart';
import '../models/application_status.dart';
import '../providers/application_providers.dart';

class SubmissionSuccessScreen extends ConsumerWidget {
  const SubmissionSuccessScreen({super.key, required this.applicationId});

  final String applicationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final app = ref.watch(applicationProvider(applicationId)).value;

    final String message;
    if (app?.status == ApplicationStatus.assigned) {
      message =
          'It has been assigned to ${app?.assignedStaffName ?? 'our staff'}, '
          'who will review your documents.';
    } else {
      message = 'We have received it. A staff member will be assigned shortly.';
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Application submitted'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.pagePadding),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.check_circle,
                size: 88,
                color: AppColors.success,
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              Text(
                'Application submitted',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              Text(
                'Your application number',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              SelectableText(
                applicationId,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: AppDimensions.spaceXl),
              CustomButton(
                label: 'Track my application',
                icon: Icons.track_changes,
                onPressed: () =>
                    context.go(AppRoutes.applicationTracking(applicationId)),
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              CustomButton(
                label: 'Back to home',
                icon: Icons.home_outlined,
                isOutlined: true,
                onPressed: () {
                  ref.read(customerTabProvider.notifier).set(0);
                  context.go(AppRoutes.customerHome);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
