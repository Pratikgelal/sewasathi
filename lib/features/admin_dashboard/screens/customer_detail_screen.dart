import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../shared/widgets/info_row.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/section_card.dart';
import '../../authentication/models/app_user.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../kyc/models/kyc_submission.dart';
import '../../kyc/providers/kyc_providers.dart';
import '../../kyc/widgets/kyc_details_view.dart';
import '../../kyc/widgets/kyc_status_chip.dart';
import '../providers/admin_providers.dart';
import '../../audit/providers/audit_providers.dart';

/// Admin: one customer's account and their FULL KYC, with approve / reject.
class CustomerDetailScreen extends ConsumerStatefulWidget {
  const CustomerDetailScreen({super.key, required this.uid});

  final String uid;

  @override
  ConsumerState<CustomerDetailScreen> createState() =>
      _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends ConsumerState<CustomerDetailScreen> {
  bool _busy = false;

  void _snack(String message, {bool error = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.error : AppColors.success,
      ),
    );
  }

  Future<void> _review({required bool approve}) async {
    String remark = '';
    if (!approve) {
      final controller = TextEditingController();
      final reason = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Reject this KYC'),
          content: TextField(
            controller: controller,
            maxLines: 3,
            autofocus: true,
            decoration: const InputDecoration(
              hintText:
                  'Tell the customer what to fix, e.g. '
                  '"Citizenship back side is blurry"',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (controller.text.trim().isEmpty) return;
                Navigator.of(ctx).pop(controller.text.trim());
              },
              child: const Text('Reject'),
            ),
          ],
        ),
      );
      controller.dispose();
      if (reason == null) return;
      remark = reason;
    }

    final adminUid = ref.read(authStateProvider).value?.uid ?? '';
    setState(() => _busy = true);
    try {
      await ref
          .read(kycServiceProvider)
          .review(
            uid: widget.uid,
            approve: approve,
            remark: remark,
            adminUid: adminUid,
          );
      await ref
          .read(auditLoggerProvider)
          .log(
            action: 'kyc_reviewed',
            details: approve
                ? 'KYC approved for ${widget.uid}.'
                : 'KYC rejected for ${widget.uid}: $remark',
          );
      if (mounted) {
        _snack(approve ? 'KYC approved.' : 'KYC rejected.', error: false);
      }
    } catch (_) {
      if (mounted) _snack('Could not save the review. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _makeStaff(AppUser user) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Make staff member?'),
        content: Text(
          '${user.fullName} will become a staff member and start receiving '
          'applications automatically. They will lose customer access.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Make staff'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _busy = true);
    try {
      await ref.read(adminServiceProvider).promoteToStaff(user);
      if (mounted) {
        _snack('${user.fullName} is now a staff member.', error: false);
      }
    } catch (_) {
      if (mounted) _snack('Could not change the role. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final userAsync = ref.watch(userByIdProvider(widget.uid));
    final kycAsync = ref.watch(kycByUidProvider(widget.uid));

    return Scaffold(
      appBar: AppBar(title: const Text('Customer details')),
      body: userAsync.when(
        loading: () => const LoadingWidget(),
        error: (e, s) =>
            const AppErrorWidget(message: 'We could not load this customer.'),
        data: (user) {
          if (user == null) {
            return const AppErrorWidget(message: 'Customer not found.');
          }
          final kyc = kycAsync.value;
          final status = kyc?.status ?? KycStatus.notSubmitted;

          return ListView(
            padding: const EdgeInsets.all(AppDimensions.pagePadding),
            children: [
              SectionCard(
                title: 'Account',
                children: [
                  InfoRow(label: 'Name', value: user.fullName),
                  InfoRow(label: 'Email', value: user.email),
                  InfoRow(label: 'Phone', value: user.phoneNumber),
                  InfoRow(label: 'Role', value: user.role),
                  InfoRow(
                    label: 'Joined',
                    value: Helpers.formatDate(user.createdAt),
                  ),
                ],
              ),
              SectionCard(
                title: 'KYC review',
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('Status', style: theme.textTheme.bodyLarge),
                      ),
                      KycStatusChip(status: status),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spaceMd),
                  if (status == KycStatus.notSubmitted)
                    const NoticeCard(
                      message: 'This customer has not submitted a KYC yet.',
                    ),
                  if (status == KycStatus.rejected &&
                      (kyc?.reviewRemark ?? '').isNotEmpty)
                    NoticeCard(
                      message: 'Rejection reason: ${kyc?.reviewRemark}',
                      icon: Icons.cancel_outlined,
                      color: AppColors.error,
                    ),
                  if (kyc != null && status != KycStatus.notSubmitted) ...[
                    Text(
                      'Submitted: ${Helpers.formatDateTime(kyc.submittedAt)}',
                      style: theme.textTheme.bodyMedium,
                    ),
                    if (kyc.reviewedAt != null)
                      Text(
                        'Reviewed: ${Helpers.formatDateTime(kyc.reviewedAt)}',
                        style: theme.textTheme.bodyMedium,
                      ),
                    const SizedBox(height: AppDimensions.spaceMd),
                    if (status != KycStatus.verified)
                      CustomButton(
                        label: 'Approve KYC',
                        icon: Icons.verified_outlined,
                        isLoading: _busy,
                        onPressed: () => _review(approve: true),
                      ),
                    if (status != KycStatus.verified)
                      const SizedBox(height: AppDimensions.spaceSm),
                    if (status != KycStatus.rejected)
                      CustomButton(
                        label: status == KycStatus.verified
                            ? 'Revoke (reject) KYC'
                            : 'Reject KYC',
                        icon: Icons.cancel_outlined,
                        isOutlined: true,
                        onPressed: _busy ? null : () => _review(approve: false),
                      ),
                  ],
                ],
              ),
              if (kyc != null && status != KycStatus.notSubmitted)
                KycDetailsView(kyc: kyc),
              if (user.role == 'customer') ...[
                const SizedBox(height: AppDimensions.spaceSm),
                CustomButton(
                  label: 'Make staff member',
                  icon: Icons.badge_outlined,
                  isOutlined: true,
                  onPressed: _busy ? null : () => _makeStaff(user),
                ),
                const SizedBox(height: AppDimensions.spaceLg),
              ],
            ],
          );
        },
      ),
    );
  }
}
