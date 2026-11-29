import 'package:flutter/material.dart';

/// The 5 stages the customer sees (US-21).
/// Stages 1-4 are stored on the application as [id]; stage 5 (Completed)
/// comes from the application status being "completed".
enum Milestone {
  submitted('submitted', 'Submitted', Icons.send),
  docsVerified('docs_verified', 'Docs Verified', Icons.fact_check_outlined),
  formPrepared('form_prepared', 'Form Prepared', Icons.description_outlined),
  submittedToOffice(
    'submitted_to_office',
    'Submitted to Office',
    Icons.account_balance,
  ),
  completed('completed', 'Completed', Icons.task_alt);

  const Milestone(this.id, this.label, this.icon);

  final String id;
  final String label;
  final IconData icon;

  static Milestone fromId(String? id) {
    for (final m in Milestone.values) {
      if (m.id == id) return m;
    }
    return Milestone.submitted;
  }

  /// The next stage staff can set with one click (null after stage 4;
  /// "Completed" is set by marking the application Completed).
  Milestone? get next {
    switch (this) {
      case Milestone.submitted:
        return Milestone.docsVerified;
      case Milestone.docsVerified:
        return Milestone.formPrepared;
      case Milestone.formPrepared:
        return Milestone.submittedToOffice;
      default:
        return null;
    }
  }
}

/// US-34. ILLUSTRATIVE processing times (days) per category. Not official.
/// The estimate also adds one day for every 5 active applications the
/// assigned staff member is holding, so a busy desk gives a later date.
class ProcessingTimes {
  ProcessingTimes._();

  static const Map<String, int> baseDays = {
    'pan': 7,
    'passport': 21,
    'driving_license': 14,
    'ward': 3,
  };

  static DateTime estimate({
    required String categoryId,
    required DateTime start,
    required int staffActiveCount,
  }) {
    final days = (baseDays[categoryId] ?? 10) + (staffActiveCount ~/ 5);
    return start.add(Duration(days: days));
  }
}
