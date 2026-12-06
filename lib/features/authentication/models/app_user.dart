import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_constants.dart';

/// A user profile stored in Firestore at users/{uid}.
/// The password is NEVER stored here; Firebase Authentication keeps it.
class AppUser {
  const AppUser({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    required this.role,
    required this.isActive,
    this.createdAt,
  });

  final String uid;
  final String fullName;
  final String email;
  final String phoneNumber;
  final String role;
  final bool isActive;
  final DateTime? createdAt;

  /// Data written when an account is first created.
  /// Role is always 'customer'; the security rules enforce this too.
  Map<String, dynamic> toCreateMap() => {
    'uid': uid,
    'fullName': fullName,
    'email': email,
    'phoneNumber': phoneNumber,
    'role': AppConstants.roleCustomer,
    'isActive': true,
    'createdAt': FieldValue.serverTimestamp(),
  };

  factory AppUser.fromMap(Map<String, dynamic> map) {
    final created = map['createdAt'];
    return AppUser(
      uid: map['uid'] as String? ?? '',
      fullName: map['fullName'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phoneNumber: map['phoneNumber'] as String? ?? '',
      role: map['role'] as String? ?? AppConstants.roleCustomer,
      isActive: map['isActive'] as bool? ?? true,
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}
