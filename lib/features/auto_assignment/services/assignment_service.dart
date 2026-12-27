import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_constants.dart';
import '../../application_intake/models/application_status.dart';
import '../../../services/notification_service.dart';
import '../models/staff_workload.dart';

/// US-11: workload-balanced automatic assignment.
///
/// DEVELOPMENT IMPLEMENTATION (Firebase Spark plan, no Cloud Functions):
/// the logic runs inside a Firestore TRANSACTION on the phone. Because the
/// transaction re-reads every candidate's workload and Firestore retries it
/// when another phone changed the same data, two simultaneous submissions
/// can never both take the same "lowest workload" slot.
///
/// BEFORE PRODUCTION, move submitApplication / retryPending / assignManually
/// into a Cloud Function (Blaze plan) and remove the client write access to
/// staff_workload and assignments from the security rules. A phone should
/// never be trusted to choose who gets work.
class AssignmentService {
  AssignmentService(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _apps =>
      _db.collection(AppConstants.applicationsCollection);
  CollectionReference<Map<String, dynamic>> get _workload =>
      _db.collection(AppConstants.staffWorkloadCollection);
  CollectionReference<Map<String, dynamic>> get _assignments =>
      _db.collection(AppConstants.assignmentsCollection);
  CollectionReference<Map<String, dynamic>> get _alerts =>
      _db.collection(AppConstants.adminAlertsCollection);

  // ---------------- reading ----------------

  Stream<List<StaffWorkload>> watchWorkloads() {
    return _workload.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => StaffWorkload.fromMap(d.id, d.data()))
          .toList();
      list.sort((a, b) => a.staffName.compareTo(b.staffName));
      return list;
    });
  }

  Stream<StaffWorkload?> watchOne(String staffId) {
    return _workload.doc(staffId).snapshots().map((s) {
      final data = s.data();
      return data == null ? null : StaffWorkload.fromMap(s.id, data);
    });
  }

  // ---------------- automatic assignment ----------------

  /// Customer submits: draft -> assigned (or pending_assignment).
  Future<AssignmentResult> submitApplication(String applicationId) {
    return _autoAssign(
      applicationId: applicationId,
      fromStatus: ApplicationStatus.draft,
      assignedBy: 'system',
      isSubmission: true,
    );
  }

  /// Admin: try again for an application waiting for staff.
  Future<AssignmentResult> retryPending({
    required String applicationId,
    required String adminUid,
  }) {
    return _autoAssign(
      applicationId: applicationId,
      fromStatus: ApplicationStatus.pendingAssignment,
      assignedBy: adminUid,
      isSubmission: false,
    );
  }

  Future<AssignmentResult> _autoAssign({
    required String applicationId,
    required ApplicationStatus fromStatus,
    required String assignedBy,
    required bool isSubmission,
  }) async {
    // 1. Who might work on it? (active + available staff)
    final candidates = await _workload
        .where('isAvailable', isEqualTo: true)
        .where('isActive', isEqualTo: true)
        .get();
    final refs = candidates.docs.map((d) => d.reference).toList();
    final appRef = _apps.doc(applicationId);

    try {
      return await _db.runTransaction<AssignmentResult>((tx) async {
        // ---- all reads first ----
        final appSnap = await tx.get(appRef);
        final appData = appSnap.data();
        if (appData == null) {
          throw const AssignmentFailure('Application not found.');
        }
        if (appData['status'] != fromStatus.id) {
          throw const AssignmentFailure(
            'This application was already submitted.',
          );
        }

        final live = <StaffWorkload>[];
        for (final ref in refs) {
          final snap = await tx.get(ref);
          final data = snap.data();
          if (data == null) continue;
          final w = StaffWorkload.fromMap(snap.id, data);
          if (w.canReceiveWork) live.add(w);
        }

        // ---- nobody available ----
        if (live.isEmpty) {
          if (isSubmission) {
            tx.update(appRef, {
              'status': ApplicationStatus.pendingAssignment.id,
              'assignedStaffId': null,
              'assignedStaffName': null,
              'submittedAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
            });
            // Notify the admin (shown on the admin dashboard).
            tx.set(_alerts.doc(applicationId), {
              'type': 'pending_assignment',
              'applicationId': applicationId,
              'message': 'No staff available for application $applicationId.',
              'resolved': false,
              'createdAt': FieldValue.serverTimestamp(),
            });
          }
          return const AssignmentResult.pending();
        }

        // ---- pick the lowest workload (ties: least recently assigned) ----
        live.sort(StaffWorkload.compareForAssignment);
        final chosen = live.first;

        // ---- writes ----
        tx.update(_workload.doc(chosen.staffId), {
          'activeApplicationCount': chosen.activeApplicationCount + 1,
          'lastAssignedAt': FieldValue.serverTimestamp(),
        });
        tx.set(_assignments.doc(), {
          'applicationId': applicationId,
          'staffId': chosen.staffId,
          'staffName': chosen.staffName,
          'assignedAt': FieldValue.serverTimestamp(),
          'assignedBy': assignedBy,
          'assignmentType': 'automatic',
          'previousStaffId': null,
        });
        tx.set(
          _db.collection(AppConstants.notificationsCollection).doc(),
          NotificationService.payload(
            userId: chosen.staffId,
            title: 'New application assigned',
            body:
                '${appData['serviceName'] ?? 'An application'} '
                '($applicationId) was assigned to you.',
            applicationId: applicationId,
            type: 'assignment',
          ),
        );
        tx.update(appRef, {
          'status': ApplicationStatus.assigned.id,
          'assignedStaffId': chosen.staffId,
          'assignedStaffName': chosen.staffName,
          if (isSubmission) 'submittedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        if (!isSubmission) {
          tx.set(_alerts.doc(applicationId), {
            'resolved': true,
            'resolvedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
        return AssignmentResult.assigned(chosen.staffId, chosen.staffName);
      });
    } on AssignmentFailure {
      rethrow;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const AssignmentFailure(
          'You are not allowed to do this. Please check the Firestore rules.',
        );
      }
      throw const AssignmentFailure(
        'Could not complete the assignment. Please try again.',
      );
    }
  }

  // ---------------- manual assignment (admin) ----------------

  /// Admin assigns a pending application, or moves an application from one
  /// staff member to another (US-28). Keeps both workload counts correct.
  Future<void> assignManually({
    required String applicationId,
    required String newStaffId,
    required String adminUid,
  }) async {
    final appRef = _apps.doc(applicationId);
    final newRef = _workload.doc(newStaffId);

    const assignable = {
      ApplicationStatus.pendingAssignment,
      ApplicationStatus.assigned,
      ApplicationStatus.underReview,
      ApplicationStatus.documentsRequired,
      ApplicationStatus.approved,
    };

    try {
      await _db.runTransaction<void>((tx) async {
        final appSnap = await tx.get(appRef);
        final data = appSnap.data();
        if (data == null) {
          throw const AssignmentFailure('Application not found.');
        }

        final status = ApplicationStatus.fromId(data['status'] as String?);
        final oldId = data['assignedStaffId'] as String?;
        if (!assignable.contains(status)) {
          throw const AssignmentFailure(
            'This application can no longer be assigned.',
          );
        }
        if (oldId == newStaffId) {
          throw const AssignmentFailure(
            'It is already assigned to this staff member.',
          );
        }

        final newSnap = await tx.get(newRef);
        final newData = newSnap.data();
        if (newData == null) {
          throw const AssignmentFailure('That staff member is not registered.');
        }
        final newStaff = StaffWorkload.fromMap(newSnap.id, newData);
        if (!newStaff.isActive) {
          throw const AssignmentFailure('That staff account is suspended.');
        }

        DocumentSnapshot<Map<String, dynamic>>? oldSnap;
        if (oldId != null) oldSnap = await tx.get(_workload.doc(oldId));

        // ---- writes ----
        final wasPending = status == ApplicationStatus.pendingAssignment;

        tx.update(newRef, {
          'activeApplicationCount': newStaff.activeApplicationCount + 1,
          'lastAssignedAt': FieldValue.serverTimestamp(),
        });

        if (oldSnap != null && oldSnap.exists) {
          final oldCount =
              (oldSnap.data()?['activeApplicationCount'] as num?)?.toInt() ?? 0;
          if (oldCount > 0) {
            tx.update(_workload.doc(oldId!), {
              'activeApplicationCount': oldCount - 1,
            });
          }
        }

        tx.set(
          _db.collection(AppConstants.notificationsCollection).doc(),
          NotificationService.payload(
            userId: newStaffId,
            title: 'Application assigned to you',
            body:
                '${data['serviceName'] ?? 'An application'} '
                '($applicationId) was assigned to you by the admin.',
            applicationId: applicationId,
            type: 'assignment',
          ),
        );
        tx.update(appRef, {
          'assignedStaffId': newStaffId,
          'assignedStaffName': newStaff.staffName,
          'status': wasPending ? ApplicationStatus.assigned.id : status.id,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        tx.set(_assignments.doc(), {
          'applicationId': applicationId,
          'staffId': newStaffId,
          'staffName': newStaff.staffName,
          'assignedAt': FieldValue.serverTimestamp(),
          'assignedBy': adminUid,
          'assignmentType': wasPending ? 'manual' : 'reassignment',
          'previousStaffId': oldId,
        });
        tx.set(_alerts.doc(applicationId), {
          'resolved': true,
          'resolvedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });
    } on AssignmentFailure {
      rethrow;
    } on FirebaseException {
      throw const AssignmentFailure(
        'Could not assign the application. Please try again.',
      );
    }
  }

  // ---------------- maintenance ----------------

  /// Re-counts every staff member's active applications from the real
  /// applications and fixes the stored counters.
  Future<void> recalculateWorkloads() async {
    final active = await _apps
        .where(
          'status',
          whereIn: [
            for (final s in ApplicationStatus.values)
              if (s.isActiveWork) s.id,
          ],
        )
        .get();

    final counts = <String, int>{};
    for (final doc in active.docs) {
      final id = doc.data()['assignedStaffId'] as String?;
      if (id != null) counts[id] = (counts[id] ?? 0) + 1;
    }

    final workloads = await _workload.get();
    final batch = _db.batch();
    for (final doc in workloads.docs) {
      batch.update(doc.reference, {
        'activeApplicationCount': counts[doc.id] ?? 0,
      });
    }
    await batch.commit();
  }

  /// Creates the workload record for a staff member if it does not exist.
  Future<void> registerStaff({
    required String staffId,
    required String staffName,
  }) async {
    final ref = _workload.doc(staffId);
    final snap = await ref.get();
    if (snap.exists) return;
    await ref.set({
      'staffId': staffId,
      'staffName': staffName,
      'activeApplicationCount': 0,
      'isAvailable': true,
      'isActive': true,
      'lastAssignedAt': null,
    });
  }

  Future<void> setAvailability(String staffId, bool available) =>
      _workload.doc(staffId).update({'isAvailable': available});
}
