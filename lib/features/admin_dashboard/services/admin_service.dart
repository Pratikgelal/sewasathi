import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_constants.dart';
import '../../authentication/models/app_user.dart';

/// Admin-only user management.
class AdminService {
  AdminService(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection(AppConstants.usersCollection);
  CollectionReference<Map<String, dynamic>> get _workload =>
      _db.collection(AppConstants.staffWorkloadCollection);

  Stream<List<AppUser>> watchUsersByRole(String role) {
    return _users.where('role', isEqualTo: role).snapshots().map((snap) {
      final list = snap.docs.map((d) => AppUser.fromMap(d.data())).toList();
      list.sort((a, b) => a.fullName.compareTo(b.fullName));
      return list;
    });
  }

  Stream<AppUser?> watchUser(String uid) {
    return _users.doc(uid).snapshots().map((s) {
      final data = s.data();
      return data == null ? null : AppUser.fromMap(data);
    });
  }

  /// Turns a customer into a staff member and registers their workload
  /// record, so the auto-assignment can give them work.
  Future<void> promoteToStaff(AppUser user) async {
    final batch = _db.batch();
    batch.update(_users.doc(user.uid), {'role': AppConstants.roleStaff});
    batch.set(_workload.doc(user.uid), {
      'staffId': user.uid,
      'staffName': user.fullName,
      'activeApplicationCount': 0,
      'isAvailable': true,
      'isActive': true,
      'lastAssignedAt': null,
    });
    await batch.commit();
  }

  /// US-43: suspend or re-activate a staff account. A suspended account is
  /// blocked by the route guard at once and gets no new applications.
  Future<void> setStaffActive(String uid, bool active) async {
    final batch = _db.batch();
    batch.update(_users.doc(uid), {'isActive': active});
    batch.set(_workload.doc(uid), {
      'isActive': active,
    }, SetOptions(merge: true));
    await batch.commit();
  }
}
