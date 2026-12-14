import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/providers/auth_providers.dart';
import '../../document_upload/providers/document_providers.dart';
import '../models/kyc_submission.dart';
import '../services/kyc_service.dart';

final kycServiceProvider = Provider<KycService>((ref) {
  return KycService(
    ref.watch(firestoreProvider),
    ref.watch(uploadServiceProvider),
  );
});

/// The signed-in customer's own KYC. null = not submitted yet.
final myKycProvider = StreamProvider<KycSubmission?>((ref) {
  final uid = ref.watch(authStateProvider).value?.uid;
  if (uid == null) return Stream.value(null);
  return ref.watch(kycServiceProvider).watch(uid);
});

/// Admin: all KYC submissions.
final allKycProvider = StreamProvider.autoDispose<List<KycSubmission>>((ref) {
  return ref.watch(kycServiceProvider).watchAll();
});

/// Admin: one customer's KYC.
final kycByUidProvider = StreamProvider.autoDispose
    .family<KycSubmission?, String>((ref, uid) {
      return ref.watch(kycServiceProvider).watch(uid);
    });

/// Remembers that the "please complete KYC" pop-up was already shown.
/// It resets whenever someone logs in or out.
class KycPromptShown extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(authStateProvider);
    return false;
  }

  void markShown() => state = true;
}

final kycPromptShownProvider = NotifierProvider<KycPromptShown, bool>(
  KycPromptShown.new,
);
