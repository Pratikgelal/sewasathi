import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/pill_badge.dart';
import '../models/kyc_submission.dart';

class KycStatusChip extends StatelessWidget {
  const KycStatusChip({super.key, required this.status});

  final KycStatus status;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case KycStatus.verified:
        return PillBadge(
          label: status.label,
          color: AppColors.success,
          icon: Icons.verified,
        );
      case KycStatus.pending:
        return PillBadge(
          label: status.label,
          color: AppColors.warning,
          icon: Icons.hourglass_top,
        );
      case KycStatus.rejected:
        return PillBadge(
          label: status.label,
          color: AppColors.error,
          icon: Icons.cancel,
        );
      case KycStatus.notSubmitted:
        return PillBadge(
          label: status.label,
          color: AppColors.textSecondary,
          icon: Icons.person_off_outlined,
        );
    }
  }
}
