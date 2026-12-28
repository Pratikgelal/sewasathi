import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../access_control/providers/access_providers.dart';
import '../../application_intake/providers/application_providers.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../notifications/providers/notification_providers.dart';
import '../models/chat_message.dart';
import '../providers/message_providers.dart';

/// US-36 + US-37: one message thread per application. The customer writes
/// to the assigned staff member, and the staff member replies in the same
/// thread, so everything stays in one place.
class MessageThreadScreen extends ConsumerStatefulWidget {
  const MessageThreadScreen({super.key, required this.applicationId});

  final String applicationId;

  @override
  ConsumerState<MessageThreadScreen> createState() =>
      _MessageThreadScreenState();
}

class _MessageThreadScreenState extends ConsumerState<MessageThreadScreen> {
  final _text = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final message = _text.text.trim();
    if (message.isEmpty || _sending) return;

    final uid = ref.read(authStateProvider).value?.uid;
    final profile = ref.read(userProfileProvider).value;
    final app = ref.read(applicationProvider(widget.applicationId)).value;
    if (uid == null || profile == null || app == null) return;

    setState(() => _sending = true);
    try {
      await ref
          .read(messageServiceProvider)
          .send(
            applicationId: widget.applicationId,
            senderId: uid,
            senderName: profile.fullName,
            senderRole: profile.role,
            text: message,
          );
      _text.clear();

      // Tell the other person (US-25).
      final recipient = profile.role == 'customer'
          ? app.assignedStaffId
          : app.customerId;
      if (recipient != null) {
        await ref
            .read(notificationServiceProvider)
            .send(
              userId: recipient,
              title: 'New message',
              body:
                  '${profile.fullName}: '
                  '${message.length > 80 ? '${message.substring(0, 80)}...' : message}',
              applicationId: widget.applicationId,
              type: 'message',
            );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not send. Please try again.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final messages = ref.watch(messagesProvider(widget.applicationId));
    final uid = ref.watch(authStateProvider).value?.uid;
    final role = ref.watch(userProfileProvider).value?.role;
    final canWrite = role == 'customer' || role == 'staff';

    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: Column(
        children: [
          Expanded(
            child: messages.when(
              loading: () => const LoadingWidget(),
              error: (e, s) => AppErrorWidget(
                message: 'We could not load the messages.',
                onRetry: () =>
                    ref.invalidate(messagesProvider(widget.applicationId)),
              ),
              data: (list) {
                if (list.isEmpty) {
                  return EmptyStateWidget(
                    icon: Icons.chat_bubble_outline,
                    title: 'No messages yet',
                    message: role == 'customer'
                        ? 'Ask your staff member a question here.'
                        : 'Messages from the customer will appear here.',
                  );
                }
                final reversed = list.reversed.toList();
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(AppDimensions.pagePadding),
                  itemCount: reversed.length,
                  itemBuilder: (context, index) => _Bubble(
                    message: reversed[index],
                    mine: reversed[index].senderId == uid,
                  ),
                );
              },
            ),
          ),
          if (canWrite)
            SafeArea(
              top: false,
              child: Container(
                color: AppColors.surface,
                padding: const EdgeInsets.all(AppDimensions.spaceSm),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _text,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 1000,
                        textCapitalization: TextCapitalization.sentences,
                        style: theme.textTheme.bodyLarge,
                        decoration: const InputDecoration(
                          hintText: 'Write a message',
                          counterText: '',
                        ),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spaceSm),
                    IconButton.filled(
                      tooltip: 'Send',
                      iconSize: 28,
                      onPressed: _sending ? null : _send,
                      icon: _sending
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.mine});

  final ChatMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppDimensions.spaceSm),
        padding: const EdgeInsets.all(AppDimensions.spaceMd),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          color: mine ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
          border: mine ? null : Border.all(color: AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!mine)
              Text(
                '${message.senderName} (${message.senderRole == 'staff' ? 'Staff' : 'Customer'})',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            Text(
              message.text,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: mine ? Colors.white : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              Helpers.formatDateTime(message.createdAt),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 12,
                color: mine ? Colors.white70 : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
