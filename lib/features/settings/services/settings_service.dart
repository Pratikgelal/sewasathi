import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_settings.dart';

class SettingsService {
  SettingsService(this._db);

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection('user_settings').doc(uid);

  Stream<UserSettings> watch(String uid) {
    return _doc(uid).snapshots().map((s) {
      final data = s.data();
      return data == null ? const UserSettings() : UserSettings.fromMap(data);
    });
  }

  Future<void> save(String uid, UserSettings settings) =>
      _doc(uid).set(settings.toMap());
}
