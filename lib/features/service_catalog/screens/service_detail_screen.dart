import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../document_checklist/widgets/checklist_section.dart';
import '../../document_checklist/widgets/instructions_section.dart';
import '../../application_intake/widgets/apply_now_button.dart';
import '../../fee_breakdown/widgets/fee_breakdown_card.dart';
import '../models/service_item.dart';
import '../widgets/service_comparison_card.dart';
import '../providers/service_providers.dart';

/// One service: description, document checklist (US-05) and fees (US-06).
class ServiceDetailScreen extends ConsumerWidget {
  const ServiceDetailScreen({super.key, required this.serviceId});

  final String serviceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(serviceByIdProvider(serviceId));
    final loading = ref.watch(servicesProvider).isLoading;

    return Scaffold(
      appBar: AppBar(title: Text(service?.title ?? 'Service')),
      body: service == null
          ? (loading
                ? const LoadingWidget()
                : const AppErrorWidget(
                    message: 'We could not find this service.',
                  ))
          : _Body(service: service),
      bottomNavigationBar: service == null
          ? null
          : ApplyNowButton(service: service),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.service});

  final ServiceItem service;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(AppDimensions.pagePadding),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.spaceMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.primary.withValues(
                        alpha: 0.08,
                      ),
                      child: Icon(
                        service.category.icon,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spaceMd),
                    Expanded(
                      child: Text(
                        service.category.title,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.spaceMd),
                Text(service.title, style: theme.textTheme.headlineMedium),
                const SizedBox(height: AppDimensions.spaceSm),
                Text(service.description, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
        ),
        if (service.isIllustrative) ...[
          const SizedBox(height: AppDimensions.spaceMd),
          const NoticeCard(
            message: AppStrings.illustrativeDataNotice,
            icon: Icons.info_outline,
            color: AppColors.warning,
          ),
        ],
        const SizedBox(height: AppDimensions.spaceMd),
        ChecklistSection(service: service),
        InstructionsSection(service: service),
        const SizedBox(height: AppDimensions.spaceMd),
        FeeBreakdownCard(service: service),
        const SizedBox(height: AppDimensions.spaceMd),
        ServiceComparisonCard(service: service),
        const SizedBox(height: AppDimensions.spaceLg),
      ],
    );
  }
}
