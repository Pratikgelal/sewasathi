import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../auto_assignment/models/staff_workload.dart';
import '../../auto_assignment/providers/assignment_providers.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../audit/providers/audit_providers.dart';

/// Bottom sheet where the admin picks a staff member, then assigns the
/// application to them (manual assignment and reassignment).
Future<void> showAssignStaffSheet(
  BuildContext context,
  WidgetRef ref, {
  required String applicationId,
  String? currentStaffId,
}) async {
  final workloads =
      ref.read(workloadsProvider).value ?? const <StaffWorkload>[];
  final candidates =
      workloads.where((w) => w.isActive && w.staffId != currentStaffId).toList()
        ..sort(StaffWorkload.compareForAssignment);

  final chosen = await showModalBottomSheet<StaffWorkload>(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      if (candidates.isEmpty) {
        return Padding(
          padding: const EdgeInsets.all(AppDimensions.pagePadding),
          child: Text(
            'No other active staff members are registered.',
            style: theme.textTheme.bodyLarge,
          ),
        );
      }
      return SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: AppDimensions.spaceMd),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.pagePadding,
              ),
              child: Text(
                'Choose a staff member',
                style: theme.textTheme.titleLarge,
              ),
            ),
            for (final w in candidates)
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.primary,
                  child: Icon(Icons.badge_outlined, color: Colors.white),
                ),
                title: Text(w.staffName, style: theme.textTheme.titleMedium),
                subtitle: Text(
                  '${w.activeApplicationCount} active application(s)'
                  '${w.isAvailable ? '' : ' - on leave'}',
                  style: theme.textTheme.bodyMedium,
                ),
                onTap: () => Navigator.of(ctx).pop(w),
              ),
          ],
        ),
      );
    },
  );
  if (chosen == null || !context.mounted) return;

  final adminUid = ref.read(authStateProvider).value?.uid ?? '';
  String message;
  Color color;
  try {
    await ref
        .read(assignmentServiceProvider)
        .assignManually(
          applicationId: applicationId,
          newStaffId: chosen.staffId,
          adminUid: adminUid,
        );
    await ref
        .read(auditLoggerProvider)
        .log(
          action: 'application_assigned',
          details: 'Assigned to ${chosen.staffName}.',
          applicationId: applicationId,
        );
    message = 'Assigned to ${chosen.staffName}.';
    color = AppColors.success;
  } on AssignmentFailure catch (e) {
    message = e.message;
    color = AppColors.error;
  } catch (_) {
    message = 'Could not assign. Please try again.';
    color = AppColors.error;
  }
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
}
