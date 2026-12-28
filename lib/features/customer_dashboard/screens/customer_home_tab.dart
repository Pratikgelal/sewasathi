import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../notifications/widgets/notification_bell.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../access_control/providers/access_providers.dart';
import '../../kyc/widgets/kyc_banner.dart';
import '../../service_catalog/models/service_category.dart';
import '../../service_catalog/providers/service_providers.dart';
import '../../service_catalog/widgets/category_card.dart';
import '../providers/customer_tab_provider.dart';

/// Customer home: greeting and the four service categories.
class CustomerHomeTab extends ConsumerWidget {
  const CustomerHomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profile = ref.watch(userProfileProvider).value;
    final fullName = profile?.fullName.trim() ?? '';
    final firstName = fullName.isEmpty ? '' : fullName.split(' ').first;

    void openServices(ServiceCategory? category) {
      ref.read(serviceCategoryFilterProvider.notifier).set(category);
      ref.read(customerTabProvider.notifier).set(1);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.appName),
        actions: const [NotificationBell()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppDimensions.pagePadding),
        children: [
          Container(
            padding: const EdgeInsets.all(AppDimensions.spaceLg),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  firstName.isEmpty ? 'Namaste' : 'Namaste, $firstName',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: AppDimensions.spaceSm),
                Text(
                  'Which government service do you need today?',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.spaceLg),
          const KycBanner(),
          Text('Browse by category', style: theme.textTheme.titleLarge),
          const SizedBox(height: AppDimensions.spaceMd),
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: AppDimensions.spaceMd,
              crossAxisSpacing: AppDimensions.spaceMd,
              mainAxisExtent: 190,
            ),
            children: [
              for (final category in ServiceCategory.values)
                CategoryCard(
                  category: category,
                  onTap: () => openServices(category),
                ),
            ],
          ),
          const SizedBox(height: AppDimensions.spaceLg),
          CustomButton(
            label: 'See all services',
            icon: Icons.grid_view_rounded,
            onPressed: () => openServices(null),
          ),
          const SizedBox(height: AppDimensions.spaceLg),
          const NoticeCard(message: AppStrings.illustrativeDataNotice),
        ],
      ),
    );
  }
}
