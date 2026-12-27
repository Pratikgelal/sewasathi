import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/providers/auth_providers.dart';
import '../models/service_category.dart';
import '../models/service_item.dart';
import '../services/service_repository.dart';

final serviceRepositoryProvider = Provider<ServiceRepository>((ref) {
  return ServiceRepository(ref.watch(firestoreProvider));
});

/// All active services. Watches the login state so the stream restarts
/// for a new user and never keeps an old "permission denied" error.
final servicesProvider = StreamProvider<List<ServiceItem>>((ref) {
  final uid = ref.watch(authStateProvider).value?.uid;
  if (uid == null) return Stream.value(const <ServiceItem>[]);
  return ref.watch(serviceRepositoryProvider).watchActiveServices();
});

/// Text typed in the search box (US-31).
class ServiceSearchQuery extends Notifier<String> {
  @override
  String build() => '';

  void set(String value) => state = value;
}

final serviceSearchQueryProvider = NotifierProvider<ServiceSearchQuery, String>(
  ServiceSearchQuery.new,
);

/// Selected category chip; null means "All" (US-31).
class ServiceCategoryFilter extends Notifier<ServiceCategory?> {
  @override
  ServiceCategory? build() => null;

  void set(ServiceCategory? value) => state = value;
}

final serviceCategoryFilterProvider =
    NotifierProvider<ServiceCategoryFilter, ServiceCategory?>(
      ServiceCategoryFilter.new,
    );

/// Services after applying the keyword search and the category filter.
/// Every typed word must appear in the title, description or category.
final filteredServicesProvider = Provider<AsyncValue<List<ServiceItem>>>((ref) {
  final services = ref.watch(servicesProvider);
  final query = ref.watch(serviceSearchQueryProvider).trim().toLowerCase();
  final category = ref.watch(serviceCategoryFilterProvider);
  final words = query.split(' ').where((w) => w.isNotEmpty).toList();

  return services.whenData((list) {
    return list.where((s) {
      if (category != null && s.category != category) return false;
      if (words.isEmpty) return true;
      final text =
          '${s.title} ${s.description} ${s.category.title} ${s.category.group}'
              .toLowerCase();
      return words.every(text.contains);
    }).toList();
  });
});

/// One service by id, taken from the already-loaded list.
final serviceByIdProvider = Provider.family<ServiceItem?, String>((ref, id) {
  final list = ref.watch(servicesProvider).value;
  return list?.where((s) => s.serviceId == id).firstOrNull;
});

/// Admin: all services including inactive ones.
final adminServicesProvider = StreamProvider.autoDispose<List<ServiceItem>>(
  (ref) => ref.watch(serviceRepositoryProvider).watchAllServices(),
);
