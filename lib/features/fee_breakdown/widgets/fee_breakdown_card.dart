import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/utils/helpers.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../service_catalog/models/service_item.dart';

/// Transparent fee table: government fee and SewaSathi fee are listed
/// separately, and the total is calculated automatically from them.
class FeeBreakdownCard extends StatelessWidget {
  const FeeBreakdownCard({super.key, required this.service});

  final ServiceItem service;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Fee breakdown', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppDimensions.spaceMd),
            _FeeRow(
              label: 'Official Government Fee',
              caption: 'Paid to the government office',
              amount: service.governmentFee,
            ),
            _FeeRow(
              label: 'SewaSathi Service Fee',
              caption: 'Our charge for helping you',
              amount: service.serviceFee,
            ),
            _FeeRow(
              label: 'Additional Charges',
              caption: 'Any other costs',
              amount: service.additionalCharges,
            ),
            const Divider(height: AppDimensions.spaceLg),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Total Estimated Amount',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Text(
                  Helpers.formatNpr(service.totalFee),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceMd),
            const NoticeCard(
              message: AppStrings.feeChangeNotice,
              icon: Icons.info_outline,
              color: AppColors.primary,
            ),
            if (service.isIllustrative) ...[
              const SizedBox(height: AppDimensions.spaceSm),
              Text(
                'These amounts are illustrative examples, not official prices.',
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FeeRow extends StatelessWidget {
  const _FeeRow({
    required this.label,
    required this.caption,
    required this.amount,
  });

  final String label;
  final String caption;
  final int amount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spaceMd),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.bodyLarge),
                Text(caption, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
          const SizedBox(width: AppDimensions.spaceSm),
          Text(
            Helpers.formatNpr(amount),
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
