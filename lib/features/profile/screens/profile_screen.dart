import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/app_l10n.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../access_control/providers/access_providers.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../kyc/models/kyc_submission.dart';
import '../../kyc/providers/kyc_providers.dart';
import '../../kyc/widgets/kyc_status_chip.dart';
import '../../settings/widgets/settings_card.dart';

/// Shows the signed-in user's details, the language setting and a Log out
/// button. Customers also see their KYC status.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profile = ref.watch(userProfileProvider).value;
    final verified = ref.watch(authStateProvider).value?.emailVerified ?? false;
    final name = profile?.fullName ?? '';
    final isCustomer = profile?.role == AppConstants.roleCustomer;
    final kyc = isCustomer ? ref.watch(myKycProvider).value : null;
    final kycStatus = kyc?.status ?? KycStatus.notSubmitted;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('My profile'))),
      body: ListView(
        padding: const EdgeInsets.all(AppDimensions.pagePadding),
        children: [
          Center(
            child: CircleAvatar(
              radius: 44,
              backgroundColor: AppColors.primary,
              child: Text(
                name.isEmpty ? '?' : name[0].toUpperCase(),
                style: theme.textTheme.headlineLarge?.copyWith(
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.spaceMd),
          Center(child: Text(name, style: theme.textTheme.headlineMedium)),
          const SizedBox(height: AppDimensions.spaceLg),
          Card(
            child: Column(
              children: [
                _InfoTile(
                  icon: Icons.email_outlined,
                  label: context.tr('Email'),
                  value: profile?.email ?? '',
                ),
                const Divider(height: 1),
                _InfoTile(
                  icon: Icons.phone_outlined,
                  label: context.tr('Phone'),
                  value: profile?.phoneNumber ?? '',
                ),
                const Divider(height: 1),
                _InfoTile(
                  icon: Icons.verified_user_outlined,
                  label: context.tr('Email status'),
                  value: context.tr(
                    verified ? 'Verified' : 'Not verified yet',
                  ),
                ),
                const Divider(height: 1),
                _InfoTile(
                  icon: Icons.badge_outlined,
                  label: context.tr('Account type'),
                  value: context.tr(_capitalize(profile?.role ?? '')),
                ),
              ],
            ),
          ),
          if (isCustomer) ...[
            const SizedBox(height: AppDimensions.spaceMd),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.spaceMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.tr('KYC verification'),
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        KycStatusChip(status: kycStatus),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.spaceMd),
                    CustomButton(
                      label: context.tr(
                        kycStatus == KycStatus.notSubmitted
                            ? 'Start KYC verification'
                            : (kycStatus == KycStatus.rejected
                                  ? 'Fix and resubmit KYC'
                                  : 'View my KYC'),
                      ),
                      icon: Icons.badge_outlined,
                      isOutlined: true,
                      onPressed: () => context.push(AppRoutes.kyc),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: AppDimensions.spaceMd),
          // US-33: the English / Nepali toggle.
          const SettingsCard(),
          const SizedBox(height: AppDimensions.spaceXl),
          CustomButton(
            label: context.tr('Log out'),
            icon: Icons.logout,
            onPressed: () => ref.read(authServiceProvider).signOut(),
          ),
        ],
      ),
    );
  }

  static String _capitalize(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      minVerticalPadding: AppDimensions.spaceMd,
      leading: Icon(icon, color: AppColors.primary),
      title: Text(label, style: theme.textTheme.bodyMedium),
      subtitle: Text(value, style: theme.textTheme.bodyLarge),
    );
  }
}
