import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../models/kyc_submission.dart';
import '../providers/kyc_providers.dart';

/// Home-screen reminder that asks the customer to complete KYC.
/// Hidden once the KYC is verified.
class KycBanner extends ConsumerWidget {
  const KycBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kycAsync = ref.watch(myKycProvider);
    if (!kycAsync.hasValue) return const SizedBox.shrink();

    final kyc = kycAsync.value;
    final status = kyc?.status ?? KycStatus.notSubmitted;
    if (status == KycStatus.verified) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final Color color;
    final IconData icon;
    final String title;
    final String message;
    final String? action;

    switch (status) {
      case KycStatus.pending:
        color = AppColors.primary;
        icon = Icons.hourglass_top;
        title = 'KYC under review';
        message =
            'We are checking your details. You can apply for services '
            'as soon as you are verified.';
        action = 'View my KYC';
      case KycStatus.rejected:
        color = AppColors.error;
        icon = Icons.cancel_outlined;
        title = 'KYC needs changes';
        final remark = (kyc?.reviewRemark ?? '').trim();
        message = remark.isEmpty
            ? 'Please correct your details and submit again.'
            : 'Reason: $remark';
        action = 'Fix and resubmit';
      default:
        color = AppColors.warning;
        icon = Icons.badge_outlined;
        title = 'Complete your KYC';
        message =
            'Verify your identity once. You need this before you can '
            'apply for any service.';
        action = 'Start KYC verification';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spaceLg),
      child: Container(
        padding: const EdgeInsets.all(AppDimensions.spaceMd),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(width: AppDimensions.spaceSm),
                Expanded(child: Text(title, style: theme.textTheme.titleLarge)),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceSm),
            Text(message, style: theme.textTheme.bodyLarge),
            const SizedBox(height: AppDimensions.spaceSm),
            TextButton(
              onPressed: () => context.push(AppRoutes.kyc),
              child: Text(action),
            ),
          ],
        ),
      ),
    );
  }
}
