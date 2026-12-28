import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/constants/app_constants.dart';
import '../models/app_user.dart';

/// An error with a message that is safe to show to the user.
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

/// All Firebase Authentication + user-profile work lives here,
/// so screens never talk to Firebase directly.
class AuthService {
  AuthService(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  /// Emits the signed-in user, or null when signed out.
  /// Firebase saves the session on the phone (persistent login).
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  // ---------------- Registration (US-01) ----------------

  /// Creates the account, saves the profile, sends the verification email.
  /// Returns true if the verification email was sent.
  Future<bool> register({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String password,
  }) async {
    final cleanEmail = email.trim();

    final UserCredential credential;
    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_messageForCode(e.code));
    }

    final user = credential.user!;

    // If saving the profile fails we delete the new account again,
    // so nobody ends up with a login but no profile.
    try {
      await user.updateDisplayName(fullName.trim());

      final profile = AppUser(
        uid: user.uid,
        fullName: fullName.trim(),
        email: cleanEmail,
        phoneNumber: phoneNumber.replaceAll(RegExp(r'[\s-]'), ''),
        role: AppConstants.roleCustomer,
        isActive: true,
      );
      await _db
          .collection(AppConstants.usersCollection)
          .doc(user.uid)
          .set(profile.toCreateMap());
    } catch (_) {
      await user.delete();
      throw const AuthFailure(
        'We could not save your profile. Please try again.',
      );
    }

    try {
      await user.sendEmailVerification();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ---------------- Login and recovery (US-02) ----------------

  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_messageForCode(e.code));
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_messageForCode(e.code));
    }
  }

  Future<void> resendVerificationEmail() async {
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_messageForCode(e.code));
    }
  }

  Future<AppUser?> fetchProfile(String uid) async {
    final doc = await _db
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .get();
    final data = doc.data();
    if (data == null) return null;
    return AppUser.fromMap(data);
  }

  Future<void> signOut() => _auth.signOut();

  String _messageForCode(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'This email is already registered. Please log in instead.';
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'weak-password':
        return 'That password is too weak. Please choose a stronger one.';
      case 'network-request-failed':
        return 'No internet connection. Please check your network.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      // Newer Firebase returns invalid-credential for BOTH a wrong
      // password and an unknown email, on purpose (privacy).
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Incorrect email or password. Please try again.';
      case 'user-disabled':
        return 'This account has been disabled. Please contact support.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
