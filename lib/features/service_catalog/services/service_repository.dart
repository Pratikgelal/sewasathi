import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_constants.dart';
import '../models/service_item.dart';
import 'sample_services.dart';

/// All Firestore access for the service catalog.
class ServiceRepository {
  ServiceRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _services =>
      _db.collection(AppConstants.servicesCollection);

  /// Live list of ACTIVE services, ordered by category then title.
  Stream<List<ServiceItem>> watchActiveServices() {
    return _services.where('isActive', isEqualTo: true).snapshots().map((snap) {
      final list = <ServiceItem>[];
      for (final doc in snap.docs) {
        final item = ServiceItem.fromMap(doc.id, doc.data());
        if (item != null) list.add(item);
      }
      list.sort((a, b) {
        final byCategory = a.category.index.compareTo(b.category.index);
        return byCategory != 0 ? byCategory : a.title.compareTo(b.title);
      });
      return list;
    });
  }

  /// Admin: every service, including inactive ones.
  Stream<List<ServiceItem>> watchAllServices() {
    return _services.snapshots().map((snap) {
      final list = <ServiceItem>[];
      for (final doc in snap.docs) {
        final item = ServiceItem.fromMap(doc.id, doc.data());
        if (item != null) list.add(item);
      }
      list.sort((a, b) {
        final byCategory = a.category.index.compareTo(b.category.index);
        return byCategory != 0 ? byCategory : a.title.compareTo(b.title);
      });
      return list;
    });
  }

  /// Admin: add a new service or save changes (US-27). Customers see the
  /// change at once because the catalog is a live stream.
  Future<void> saveService(ServiceItem service) =>
      _services.doc(service.serviceId).set(service.toMap());

  Future<void> setActive(String serviceId, bool active) =>
      _services.doc(serviceId).update({'isActive': active});

  static String newServiceId() =>
      'svc_${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}';

  /// Writes the illustrative sample services. Only an admin can do this
  /// (Firestore rules enforce it). Safe to run again: it overwrites.
  Future<void> seedSampleServices() async {
    final batch = _db.batch();
    for (final service in SampleServices.all) {
      batch.set(_services.doc(service.serviceId), service.toMap());
    }
    await batch.commit();
  }
}
