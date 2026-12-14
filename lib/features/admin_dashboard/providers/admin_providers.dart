
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../application_intake/models/application_item.dart';
import '../../application_intake/providers/application_providers.dart';
import '../../authentication/models/app_user.dart';
import '../../authentication/providers/auth_providers.dart';
import '../services/admin_service.dart';

final adminServiceProvider = Provider<AdminService>(
  (ref) => AdminService(ref.watch(firestoreProvider)),
);

/// Admin bottom navigation:
/// 0 Dashboard, 1 Applications, 2 Staff, 3 Customers, 4 Profile.
class AdminTab extends Notifier<int> {
  @override
  int build() => 0;

  void set(int index) => state = index;
}

final adminTabProvider = NotifierProvider<AdminTab, int>(AdminTab.new);

final allApplicationsProvider =
    StreamProvider.autoDispose<List<ApplicationItem>>((ref) {
      return ref.watch(applicationServiceProvider).watchAll();
    });

final customersProvider = StreamProvider.autoDispose<List<AppUser>>((ref) {
  return ref
      .watch(adminServiceProvider)
      .watchUsersByRole(AppConstants.roleCustomer);
});

final staffUsersProvider = StreamProvider.autoDispose<List<AppUser>>((ref) {
  return ref
      .watch(adminServiceProvider)
      .watchUsersByRole(AppConstants.roleStaff);
});

final userByIdProvider = StreamProvider.autoDispose.family<AppUser?, String>((
  ref,
  uid,
) {
  return ref.watch(adminServiceProvider).watchUser(uid);
});

/// Number of open "no staff available" alerts.
final openAlertsCountProvider = StreamProvider.autoDispose<int>((ref) {
  return ref
      .watch(firestoreProvider)
      .collection(AppConstants.adminAlertsCollection)
      .where('resolved', isEqualTo: false)
      .snapshots()
      .map((snap) => snap.docs.length);
});
