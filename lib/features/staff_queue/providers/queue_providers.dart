import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application_intake/models/application_item.dart';
import '../../application_intake/models/application_status.dart';
import '../../application_intake/providers/application_providers.dart';
import '../../authentication/providers/auth_providers.dart';

/// Applications assigned to the signed-in staff member.
final staffQueueProvider = StreamProvider<List<ApplicationItem>>((ref) {
  final uid = ref.watch(authStateProvider).value?.uid;
  if (uid == null) return Stream.value(const <ApplicationItem>[]);
  return ref.watch(applicationServiceProvider).watchAssignedTo(uid);
});

class QueueSearch extends Notifier<String> {
  @override
  String build() => '';

  void set(String value) => state = value;
}

final queueSearchProvider = NotifierProvider<QueueSearch, String>(
  QueueSearch.new,
);

/// null = all statuses.
class QueueStatusFilter extends Notifier<ApplicationStatus?> {
  @override
  ApplicationStatus? build() => null;

  void set(ApplicationStatus? value) => state = value;
}

final queueStatusFilterProvider =
    NotifierProvider<QueueStatusFilter, ApplicationStatus?>(
      QueueStatusFilter.new,
    );

/// The queue after search and status filter, in priority order (US-12).
final filteredQueueProvider = Provider<AsyncValue<List<ApplicationItem>>>((
  ref,
) {
  final query = ref.watch(queueSearchProvider).trim().toLowerCase();
  final status = ref.watch(queueStatusFilterProvider);

  return ref.watch(staffQueueProvider).whenData((list) {
    final result = list.where((a) {
      if (status != null && a.status != status) return false;
      if (query.isEmpty) return true;
      final text = '${a.applicationId} ${a.customerName} ${a.serviceName}'
          .toLowerCase();
      return text.contains(query);
    }).toList();
    result.sort(ApplicationItem.compareForQueue);
    return result;
  });
});
