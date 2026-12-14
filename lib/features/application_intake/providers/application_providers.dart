import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/providers/auth_providers.dart';
import '../../document_upload/providers/document_providers.dart';
import '../models/application_item.dart';
import '../services/draft_form_service.dart';
import '../services/application_service.dart';

final applicationServiceProvider = Provider<ApplicationService>(
  (ref) => ApplicationService(ref.watch(firestoreProvider)),
);

/// The signed-in customer's applications, newest first.
final myApplicationsProvider = StreamProvider<List<ApplicationItem>>((ref) {
  final uid = ref.watch(authStateProvider).value?.uid;
  if (uid == null) return Stream.value(const <ApplicationItem>[]);
  return ref.watch(applicationServiceProvider).watchForCustomer(uid);
});

/// One application, live (customer, staff and admin screens).
final applicationProvider = StreamProvider.autoDispose
    .family<ApplicationItem?, String>((ref, id) {
      return ref.watch(applicationServiceProvider).watchOne(id);
    });

final draftFormServiceProvider = Provider<DraftFormService>(
  (ref) => DraftFormService(
    ref.watch(firestoreProvider),
    ref.watch(uploadServiceProvider),
  ),
);
