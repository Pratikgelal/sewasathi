import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_dimensions.dart';

/// Logo + title shown at the top of the login and register screens.
class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Image.asset(
          AppConstants.logoAsset,
          height: 88,
          // Decode at a small size: the original file is 2752x1536.
          cacheHeight: 264,
          errorBuilder: (context, error, stackTrace) => const Icon(
            Icons.account_balance,
            size: 72,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: AppDimensions.spaceSm),
        Text(
          AppStrings.appName,
          style: theme.textTheme.titleLarge?.copyWith(color: AppColors.primary),
        ),
        const SizedBox(height: AppDimensions.spaceLg),
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: AppDimensions.spaceSm),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }
}
