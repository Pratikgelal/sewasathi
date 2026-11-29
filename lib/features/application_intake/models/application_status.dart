import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

/// The life cycle of an application. [id] is the value stored in Firestore.
enum ApplicationStatus {
  draft('draft', 'Draft', Icons.edit_note, AppColors.textSecondary),
  submitted('submitted', 'Submitted', Icons.send, AppColors.primary),
  pendingAssignment(
    'pending_assignment',
    'Pending Assignment',
    Icons.hourglass_top,
    AppColors.warning,
  ),
  assigned(
    'assigned',
    'Assigned',
    Icons.assignment_ind_outlined,
    AppColors.primary,
  ),
  underReview(
    'under_review',
    'Under Review',
    Icons.manage_search,
    AppColors.secondary,
  ),
  documentsRequired(
    'documents_required',
    'Documents Required',
    Icons.report_problem_outlined,
    AppColors.error,
  ),
  approved('approved', 'Approved', Icons.verified_outlined, AppColors.success),
  rejected('rejected', 'Rejected', Icons.cancel_outlined, AppColors.error),
  completed('completed', 'Completed', Icons.task_alt, AppColors.success);

  const ApplicationStatus(this.id, this.label, this.icon, this.color);

  final String id;
  final String label;
  final IconData icon;
  final Color color;

  static ApplicationStatus fromId(String? id) {
    for (final status in ApplicationStatus.values) {
      if (status.id == id) return status;
    }
    return ApplicationStatus.draft;
  }

  /// "Active" work counts towards a staff member's workload.
  bool get isActiveWork =>
      this == assigned ||
      this == underReview ||
      this == documentsRequired ||
      this == approved;

  /// Statuses a staff member may move this application to.
  List<ApplicationStatus> get staffNext {
    switch (this) {
      case ApplicationStatus.assigned:
        return const [underReview, documentsRequired, rejected];
      case ApplicationStatus.underReview:
        return const [documentsRequired, approved, rejected];
      case ApplicationStatus.documentsRequired:
        return const [underReview, rejected];
      case ApplicationStatus.approved:
        return const [completed, underReview];
      default:
        return const [];
    }
  }
}

enum ApplicationPriority {
  high('high', 'High', 0, AppColors.error),
  medium('medium', 'Medium', 1, AppColors.warning),
  low('low', 'Low', 2, AppColors.success);

  const ApplicationPriority(this.id, this.label, this.rank, this.color);

  final String id;
  final String label;

  /// Lower rank = more urgent (used for sorting).
  final int rank;
  final Color color;

  static ApplicationPriority fromId(String? id) {
    for (final p in ApplicationPriority.values) {
      if (p.id == id) return p;
    }
    return ApplicationPriority.medium;
  }
}
