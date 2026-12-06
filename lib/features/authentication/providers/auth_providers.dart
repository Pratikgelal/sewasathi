import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/auth_service.dart';

final firebaseAuthProvider = Provider<FirebaseAuth>(
  (ref) => FirebaseAuth.instance,
);

final firestoreProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseFirestore.instance,
);

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(
    ref.watch(firebaseAuthProvider),
    ref.watch(firestoreProvider),
  );
});

/// The signed-in Firebase user (null when logged out). Updates live.
final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges();
});

// ---------------- Registration ----------------

/// True while registration runs. Firebase signs the new user in for a
/// moment, and the router must not redirect during that time.
class RegistrationInProgress extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final registrationInProgressProvider =
    NotifierProvider<RegistrationInProgress, bool>(RegistrationInProgress.new);

/// The state value is "was the verification email sent?".
class RegisterController extends AsyncNotifier<bool> {
  @override
  FutureOr<bool> build() => false;

  Future<void> register({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String password,
  }) async {
    final flag = ref.read(registrationInProgressProvider.notifier);
    flag.set(true);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final service = ref.read(authServiceProvider);
      final emailSent = await service.register(
        fullName: fullName,
        email: email,
        phoneNumber: phoneNumber,
        password: password,
      );
      // After registering we sign out, so the person logs in on purpose.
      await service.signOut();
      return emailSent;
    });
    flag.set(false);
  }
}

final registerControllerProvider =
    AsyncNotifierProvider<RegisterController, bool>(RegisterController.new);

// ---------------- Login ----------------

class LoginController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> signIn({required String email, required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(authServiceProvider)
          .signIn(email: email, password: password),
    );
  }
}

final loginControllerProvider = AsyncNotifierProvider<LoginController, void>(
  LoginController.new,
);

// ---------------- Forgot password ----------------

class ForgotPasswordController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> sendReset(String email) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(authServiceProvider).sendPasswordReset(email),
    );
  }
}

final forgotPasswordControllerProvider =
    AsyncNotifierProvider<ForgotPasswordController, void>(
      ForgotPasswordController.new,
    );
