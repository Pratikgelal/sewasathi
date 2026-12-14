import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../authentication/providers/auth_providers.dart';
import '../models/user_role.dart';
import '../providers/access_providers.dart';

/// Shown when the user opens a page their role does not allow,
/// or when the account cannot be used.
class AccessDeniedScreen extends ConsumerWidget {
  const AccessDeniedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profile = ref.watch(userProfileProvider).value;
    final role = UserRole.fromString(profile?.role);
    final usable = profile != null && profile.isActive && role != null;

    final String message;
    if (profile == null) {
      message =
          'We could not load your account details. '
          'Please log out and try again.';
    } else if (!profile.isActive) {
      message = 'Your account has been disabled. Please contact support.';
    } else {
      message = 'You do not have permission to open this page.';
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Access denied')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.pagePadding),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.lock_outline, size: 72, color: AppColors.error),
              const SizedBox(height: AppDimensions.spaceMd),
              Text(
                'Access denied',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: AppDimensions.spaceXl),
              if (usable) ...[
                CustomButton(
                  label: 'Back to my dashboard',
                  icon: Icons.home_outlined,
                  onPressed: () => context.go(role.homePath),
                ),
                const SizedBox(height: AppDimensions.spaceMd),
              ],
              CustomButton(
                label: 'Log out',
                icon: Icons.logout,
                isOutlined: true,
                onPressed: () => ref.read(authServiceProvider).signOut(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
