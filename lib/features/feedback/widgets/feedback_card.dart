import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../shared/widgets/section_card.dart';
import '../../application_intake/models/application_item.dart';
import '../../application_intake/models/application_status.dart';
import '../providers/feedback_providers.dart';

/// US-40: after the application is completed, the customer rates the staff
/// member and may leave a comment.
class FeedbackCard extends ConsumerStatefulWidget {
  const FeedbackCard({super.key, required this.application});

  final ApplicationItem application;

  @override
  ConsumerState<FeedbackCard> createState() => _FeedbackCardState();
}

class _FeedbackCardState extends ConsumerState<FeedbackCard> {
  int _rating = 0;
  final _comment = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Widget _stars(int value, {ValueChanged<int>? onChanged}) {
    return Row(
      children: [
        for (var i = 1; i <= 5; i++)
          IconButton(
            iconSize: 40,
            tooltip: '$i star${i == 1 ? '' : 's'}',
            onPressed: onChanged == null ? null : () => onChanged(i),
            icon: Icon(
              i <= value ? Icons.star : Icons.star_border,
              color: AppColors.warning,
            ),
          ),
      ],
    );
  }

  Future<void> _submit() async {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please tap a star to rate.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    setState(() => _busy = true);
    String message;
    Color color;
    try {
      await ref
          .read(feedbackServiceProvider)
          .submit(
            application: widget.application,
            rating: _rating,
            comment: _comment.text,
          );
      message = 'Thank you for your feedback.';
      color = AppColors.success;
    } catch (_) {
      message = 'Could not save your feedback. Please try again.';
      color = AppColors.error;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.application;
    if (app.status != ApplicationStatus.completed ||
        (app.assignedStaffId ?? '').isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final existing = ref.watch(feedbackProvider(app.applicationId));

    return SectionCard(
      title: 'Rate your staff member',
      children: [
        existing.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, s) => Text(
            'Could not load feedback.',
            style: theme.textTheme.bodyLarge,
          ),
          data: (entry) {
            if (entry != null) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Thank you! You rated ${entry.staffName}:',
                    style: theme.textTheme.bodyLarge,
                  ),
                  _stars(entry.rating),
                  if (entry.comment.isNotEmpty)
                    Text(entry.comment, style: theme.textTheme.bodyLarge),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'How was your experience with ${app.assignedStaffName}?',
                  style: theme.textTheme.bodyLarge,
                ),
                _stars(_rating, onChanged: (v) => setState(() => _rating = v)),
                TextField(
                  controller: _comment,
                  maxLines: 3,
                  maxLength: 500,
                  style: theme.textTheme.bodyLarge,
                  decoration: const InputDecoration(
                    hintText: 'Write a comment (optional)',
                  ),
                ),
                const SizedBox(height: AppDimensions.spaceSm),
                CustomButton(
                  label: 'Send feedback',
                  icon: Icons.send,
                  isLoading: _busy,
                  onPressed: _submit,
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
