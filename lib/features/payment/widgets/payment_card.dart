import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../shared/widgets/pill_badge.dart';
import '../../../shared/widgets/section_card.dart';
import '../../application_intake/models/application_item.dart';
import '../../application_intake/models/application_status.dart';

/// Payment status of an application on the customer's tracking screen.
class PaymentCard extends StatelessWidget {
  const PaymentCard({super.key, required this.application});

  final ApplicationItem application;

  @override
  Widget build(BuildContext context) {
    final app = application;
    if (app.status == ApplicationStatus.draft ||
        app.status == ApplicationStatus.rejected) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);

    return SectionCard(
      title: 'Payment',
      children: [
        if (app.isPaid) ...[
          const PillBadge(
            label: 'Paid',
            color: AppColors.success,
            icon: Icons.check_circle,
          ),
          const SizedBox(height: AppDimensions.spaceMd),
          CustomButton(
            label: 'Download receipt',
            icon: Icons.receipt_long_outlined,
            isOutlined: true,
            onPressed: () => context.push(AppRoutes.receipt(app.applicationId)),
          ),
        ] else ...[
          Text(
            'Amount due: ${Helpers.formatNpr(app.totalFee)}',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Pay online with eSewa or Khalti.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppDimensions.spaceMd),
          CustomButton(
            label: 'Pay now',
            icon: Icons.payments_outlined,
            onPressed: () => context.push(AppRoutes.pay(app.applicationId)),
          ),
        ],
      ],
    );
  }
}
