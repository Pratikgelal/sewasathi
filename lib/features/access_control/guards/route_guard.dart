import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/routes/app_router.dart';
import '../../authentication/models/app_user.dart';
import '../models/user_role.dart';

/// Decides where the user may go. Returns null to allow the requested
/// location, or the path to redirect to.
///
/// Rules:
///  1. Signed out            -> only login / register / forgot-password.
///  2. Signed in, no usable profile, disabled, or unknown role
///                           -> access-denied page.
///  3. Signed in with a role -> only that role's own area.
///  4. Anything else         -> access-denied page.
///
/// Runs on EVERY navigation. Firestore security rules protect the data.
class RouteGuard {
  RouteGuard._();

  static const Set<String> _publicRoutes = {
    AppRoutes.login,
    AppRoutes.register,
    AppRoutes.forgotPassword,
  };

  static String? redirect({
    required String location,
    required AsyncValue<User?> auth,
    required AsyncValue<AppUser?> profile,
    required bool registering,
  }) {
    // Do not interrupt the registration flow.
    if (registering) return null;

    // Still checking the saved session.
    if (auth.isLoading) return _go(location, AppRoutes.splash);

    final isPublic = _publicRoutes.contains(location);

    // Rule 1: signed out.
    if (auth.value == null) return isPublic ? null : AppRoutes.login;

    // Signed in: wait until the profile (role) is known.
    if (profile.isLoading) return _go(location, AppRoutes.splash);

    // Rule 2: no usable profile, disabled account, or unknown role.
    final user = profile.value;
    final role = UserRole.fromString(user?.role);
    if (user == null || !user.isActive || role == null) {
      return _go(location, AppRoutes.accessDenied);
    }

    // Signed-in users do not need splash/login/register.
    if (location == AppRoutes.splash || isPublic) return role.homePath;

    // The access-denied page itself is always viewable.
    if (location == AppRoutes.accessDenied) return null;

    // Rules 3 and 4: only the user's own area.
    return role.canOpen(location) ? null : AppRoutes.accessDenied;
  }

  /// Redirect to [target] unless we are already there (avoids loops).
  static String? _go(String location, String target) =>
      location == target ? null : target;
}

