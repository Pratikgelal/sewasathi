import 'package:cloud_firestore/cloud_firestore.dart';

/// One staff member's workload, stored at staff_workload/{staffId}.
class StaffWorkload {
  const StaffWorkload({
    required this.staffId,
    required this.staffName,
    required this.activeApplicationCount,
    required this.isAvailable,
    required this.isActive,
    this.lastAssignedAt,
  });

  final String staffId;
  final String staffName;
  final int activeApplicationCount;

  /// Staff can switch this off (e.g. on leave) to stop getting new work.
  final bool isAvailable;

  /// Controlled by the admin. A suspended account is not active.
  final bool isActive;
  final DateTime? lastAssignedAt;

  bool get canReceiveWork => isAvailable && isActive;

  static StaffWorkload fromMap(String id, Map<String, dynamic> map) {
    final last = map['lastAssignedAt'];
    return StaffWorkload(
      staffId: id,
      staffName: map['staffName'] as String? ?? '',
      activeApplicationCount:
          (map['activeApplicationCount'] as num?)?.toInt() ?? 0,
      isAvailable: map['isAvailable'] as bool? ?? false,
      isActive: map['isActive'] as bool? ?? false,
      lastAssignedAt: last is Timestamp ? last.toDate() : null,
    );
  }

  /// Fair order: lowest workload first. On a tie, the person who was
  /// assigned work LEAST recently (or never) goes first (round-robin).
  static int compareForAssignment(StaffWorkload a, StaffWorkload b) {
    final byCount = a.activeApplicationCount.compareTo(
      b.activeApplicationCount,
    );
    if (byCount != 0) return byCount;

    final aTime = a.lastAssignedAt;
    final bTime = b.lastAssignedAt;
    if (aTime == null && bTime != null) return -1;
    if (aTime != null && bTime == null) return 1;
    if (aTime != null && bTime != null) {
      final byTime = aTime.compareTo(bTime);
      if (byTime != 0) return byTime;
    }
    return a.staffId.compareTo(b.staffId);
  }
}

class AssignmentResult {
  const AssignmentResult.assigned(this.staffId, this.staffName)
    : assigned = true;
  const AssignmentResult.pending()
    : assigned = false,
      staffId = null,
      staffName = null;

  final bool assigned;
  final String? staffId;
  final String? staffName;
}

class AssignmentFailure implements Exception {
  const AssignmentFailure(this.message);
  final String message;

  @override
  String toString() => message;
}
