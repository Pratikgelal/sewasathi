import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../authentication/models/app_user.dart';
import '../../authentication/providers/auth_providers.dart';

/// Live profile (including role) of the signed-in user.
/// Emits null when signed out or when the profile document is missing.
final userProfileProvider = StreamProvider<AppUser?>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(null);

  return ref
      .watch(firestoreProvider)
      .collection(AppConstants.usersCollection)
      .doc(user.uid)
      .snapshots()
      .map((snapshot) {
        final data = snapshot.data();
        return data == null ? null : AppUser.fromMap(data);
      });
});
