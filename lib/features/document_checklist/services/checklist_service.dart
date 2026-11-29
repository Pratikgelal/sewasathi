import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_constants.dart';

/// Saves which documents a customer has marked as prepared, at
/// users/{uid}/checklists/{serviceId}. Only the owner can read or write it.
class ChecklistService {
  ChecklistService(this._db);

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid, String serviceId) =>
      _db
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .collection('checklists')
          .doc(serviceId);

  Stream<Set<String>> watchChecked(String uid, String serviceId) {
    return _doc(uid, serviceId).snapshots().map((snapshot) {
      final checked = snapshot.data()?['checked'];
      return checked is List ? checked.whereType<String>().toSet() : <String>{};
    });
  }

  Future<void> saveChecked({
    required String uid,
    required String serviceId,
    required Set<String> checked,
  }) {
    return _doc(uid, serviceId).set({
      'serviceId': serviceId,
      'checked': checked.toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
