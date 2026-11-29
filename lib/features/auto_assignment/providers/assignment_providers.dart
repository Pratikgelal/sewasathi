import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../access_control/providers/access_providers.dart';
import '../../authentication/providers/auth_providers.dart';
import '../models/staff_workload.dart';
import '../services/assignment_service.dart';

final assignmentServiceProvider = Provider<AssignmentService>(
  (ref) => AssignmentService(ref.watch(firestoreProvider)),
);

/// Every staff member's workload (admin screens and manual assignment).
final workloadsProvider = StreamProvider.autoDispose<List<StaffWorkload>>(
  (ref) => ref.watch(assignmentServiceProvider).watchWorkloads(),
);

/// The signed-in staff member's own workload.
final myWorkloadProvider = StreamProvider.autoDispose<StaffWorkload?>((ref) {
  final uid = ref.watch(authStateProvider).value?.uid;
  if (uid == null) return Stream.value(null);
  return ref.watch(assignmentServiceProvider).watchOne(uid);
});

/// Makes sure a staff member has a workload record (runs once on login).
final staffWorkloadEnsureProvider = FutureProvider.autoDispose<void>((
  ref,
) async {
  final profile = ref.watch(userProfileProvider).value;
  if (profile == null) return;
  await ref
      .read(assignmentServiceProvider)
      .registerStaff(staffId: profile.uid, staffName: profile.fullName);
});

/// One staff member's workload by id (used for the estimated completion date).
final workloadByIdProvider = StreamProvider.autoDispose
    .family<StaffWorkload?, String>((ref, staffId) {
      return ref.watch(assignmentServiceProvider).watchOne(staffId);
    });
