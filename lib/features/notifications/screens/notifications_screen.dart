import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../shared/models/app_notification.dart';
import '../../access_control/providers/access_providers.dart';
import '../providers/notification_providers.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    AppNotification n,
    String? role,
  ) async {
    if (!n.read) {
      try {
        await ref.read(notificationServiceProvider).markRead(n.id);
      } catch (_) {}
    }
    if (n.applicationId.isEmpty || !context.mounted) return;

    final String? path;
    switch (role) {
      case 'customer':
        path = AppRoutes.applicationTracking(n.applicationId);
      case 'staff':
        path = AppRoutes.staffApplication(n.applicationId);
      case 'admin':
        path = AppRoutes.adminApplication(n.applicationId);
      default:
        path = null;
    }
    if (path == null) return;

    // Close this screen first, then open the application.
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push(path);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final async = ref.watch(notificationsProvider);
    final role = ref.watch(userProfileProvider).value?.role;
    final unreadIds = (async.value ?? const <AppNotification>[])
        .where((n) => !n.read)
        .map((n) => n.id)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (unreadIds.isNotEmpty)
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              onPressed: () =>
                  ref.read(notificationServiceProvider).markAllRead(unreadIds),
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: async.when(
        loading: () => const LoadingWidget(),
        error: (e, s) => AppErrorWidget(
          message: 'We could not load your notifications.',
          onRetry: () => ref.invalidate(notificationsProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.notifications_none,
              title: 'No notifications yet',
              message: 'Updates about your applications will appear here.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppDimensions.pagePadding),
            itemCount: list.length,
            separatorBuilder: (context, index) =>
                const SizedBox(height: AppDimensions.spaceSm),
            itemBuilder: (context, index) {
              final n = list[index];
              return Card(
                color: n.read
                    ? Theme.of(context).colorScheme.surface
                    : AppColors.secondary.withValues(alpha: 0.10),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(AppDimensions.spaceMd),
                  leading: Icon(
                    n.type == 'message'
                        ? Icons.chat_bubble_outline
                        : Icons.notifications_active_outlined,
                    color: AppColors.primary,
                    size: 30,
                  ),
                  title: Text(
                    n.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: n.read ? FontWeight.w500 : FontWeight.w800,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(n.body, style: theme.textTheme.bodyLarge),
                      const SizedBox(height: 4),
                      Text(
                        Helpers.formatDateTime(n.createdAt),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                  trailing: n.read
                      ? null
                      : const Icon(
                          Icons.circle,
                          size: 12,
                          color: AppColors.error,
                        ),
                  onTap: () => _open(context, ref, n, role),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
