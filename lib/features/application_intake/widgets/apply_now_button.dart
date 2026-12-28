import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../access_control/providers/access_providers.dart';
import '../../kyc/models/kyc_submission.dart';
import '../../kyc/providers/kyc_providers.dart';
import '../../service_catalog/models/service_item.dart';
import '../models/application_status.dart';
import '../providers/application_providers.dart';

/// US-07: "Apply Now". Asks for KYC first if the customer is not verified,
/// otherwise opens (or resumes) an application in one tap.
class ApplyNowButton extends ConsumerStatefulWidget {
  const ApplyNowButton({super.key, required this.service});

  final ServiceItem service;

  @override
  ConsumerState<ApplyNowButton> createState() => _ApplyNowButtonState();
}

class _ApplyNowButtonState extends ConsumerState<ApplyNowButton> {
  bool _loading = false;

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  Future<void> _kycDialog(KycStatus status) {
    final pending = status == KycStatus.pending;
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.badge_outlined,
          size: 48,
          color: AppColors.warning,
        ),
        title: Text(pending ? 'KYC under review' : 'KYC verification needed'),
        content: Text(
          pending
              ? 'Your KYC is being checked. You can apply as soon as it is verified.'
              : 'Before you can apply, we need to verify your identity once. '
                    'It only takes a few minutes.',
          style: Theme.of(ctx).textTheme.bodyLarge,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Not now'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.push(AppRoutes.kyc);
            },
            child: Text(pending ? 'View my KYC' : 'Verify now'),
          ),
        ],
      ),
    );
  }

  Future<void> _apply() async {
    setState(() => _loading = true);
    try {
      final kyc = await ref.read(myKycProvider.future);
      final status = kyc?.status ?? KycStatus.notSubmitted;
      if (status != KycStatus.verified) {
        if (mounted) await _kycDialog(status);
        return;
      }

      final profile = ref.read(userProfileProvider).value;
      if (profile == null) {
        _snack('We could not load your profile. Please try again.');
        return;
      }

      // Resume an unfinished draft for the same service, if there is one.
      final apps = await ref.read(myApplicationsProvider.future);
      final existing = apps
          .where(
            (a) =>
                a.status == ApplicationStatus.draft &&
                a.serviceId == widget.service.serviceId,
          )
          .firstOrNull;

      final id =
          existing?.applicationId ??
          await ref
              .read(applicationServiceProvider)
              .createDraft(
                customer: profile,
                service: widget.service,
                kycSnapshot: kyc?.fields ?? <String, String>{},
              );

      if (mounted) context.push(AppRoutes.applyForm(id));
    } catch (_) {
      if (mounted) {
        _snack('We could not start the application. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.spaceMd),
          child: CustomButton(
            label: 'Apply Now',
            icon: Icons.arrow_forward,
            isLoading: _loading,
            onPressed: _apply,
          ),
        ),
      ),
    );
  }
}
