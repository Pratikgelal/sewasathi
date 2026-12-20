import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/notification_service.dart';
import '../../../shared/models/app_notification.dart';
import '../../authentication/providers/auth_providers.dart';

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(ref.watch(firestoreProvider)),
);

/// The signed-in user's notifications, newest first.
final notificationsProvider = StreamProvider.autoDispose<List<AppNotification>>(
  (ref) {
    final uid = ref.watch(authStateProvider).value?.uid;
    if (uid == null) return Stream.value(const <AppNotification>[]);
    return ref.watch(notificationServiceProvider).watch(uid);
  },
);

final unreadCountProvider = Provider.autoDispose<int>((ref) {
  final list =
      ref.watch(notificationsProvider).value ?? const <AppNotification>[];
  return list.where((n) => !n.read).length;
});
