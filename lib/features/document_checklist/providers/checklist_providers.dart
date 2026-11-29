import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/providers/auth_providers.dart';
import '../services/checklist_service.dart';

final checklistServiceProvider = Provider<ChecklistService>((ref) {
  return ChecklistService(ref.watch(firestoreProvider));
});

/// The documents the signed-in customer has ticked for one service.
final checklistProvider = StreamProvider.family<Set<String>, String>((
  ref,
  serviceId,
) {
  final uid = ref.watch(authStateProvider).value?.uid;
  if (uid == null) return Stream.value(<String>{});
  return ref.watch(checklistServiceProvider).watchChecked(uid, serviceId);
});
