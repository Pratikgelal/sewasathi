import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../messaging/screens/message_thread_screen.dart';
import '../../notifications/providers/notification_providers.dart';

import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../shared/widgets/section_card.dart';
import '../../document_upload/models/application_document.dart';
import '../../document_upload/providers/document_providers.dart';
import '../../document_upload/widgets/document_list_section.dart';
import '../models/application_item.dart';
import '../models/application_status.dart';
import '../providers/application_providers.dart';
import '../widgets/application_summary_cards.dart';
import '../widgets/draft_form_card.dart';
import '../widgets/final_document_card.dart';
import '../widgets/progress_tracker.dart';
import '../../payment/widgets/payment_card.dart';
import '../../feedback/widgets/feedback_card.dart';

/// Customer view of one application: progress tracker, alerts for rejected
/// documents, re-upload, draft form confirmation, details.
class ApplicationTrackingScreen extends ConsumerStatefulWidget {
  const ApplicationTrackingScreen({super.key, required this.applicationId});

  final String applicationId;

  @override
  ConsumerState<ApplicationTrackingScreen> createState() =>
      _ApplicationTrackingScreenState();
}

class _ApplicationTrackingScreenState
    extends ConsumerState<ApplicationTrackingScreen> {
  bool _sending = false;

  Future<void> _sendBack() async {
    setState(() => _sending = true);
    String message;
    Color color;
    try {
      await ref
          .read(applicationServiceProvider)
          .sendBackForReview(widget.applicationId);
      final staffId = ref
          .read(applicationProvider(widget.applicationId))
          .value
          ?.assignedStaffId;
      if (staffId != null) {
        await ref
            .read(notificationServiceProvider)
            .send(
              userId: staffId,
              title: 'Documents re-uploaded',
              body:
                  'The customer re-uploaded documents for '
                  '${widget.applicationId}. Please review them.',
              applicationId: widget.applicationId,
            );
      }
      message = 'Sent to our staff for review.';
      color = AppColors.success;
    } catch (_) {
      message = 'Could not send. Please try again.';
      color = AppColors.error;
    }
    if (!mounted) return;
    setState(() => _sending = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  @override
  Widget build(BuildContext context) {
    final appAsync = ref.watch(applicationProvider(widget.applicationId));
    final docs =
        ref.watch(applicationDocumentsProvider(widget.applicationId)).value ??
        const <ApplicationDocument>[];

    return Scaffold(
      appBar: AppBar(title: const Text('Track application')),
      body: appAsync.when(
        loading: () => const LoadingWidget(),
        error: (e, s) => const AppErrorWidget(
          message: 'We could not load this application.',
        ),
        data: (app) {
          if (app == null) {
            return const AppErrorWidget(message: 'Application not found.');
          }
          return _buildBody(app, docs);
        },
      ),
    );
  }

  Widget _buildBody(ApplicationItem app, List<ApplicationDocument> docs) {
    final theme = Theme.of(context);
    final rejected = docs.where((d) => d.isRejected).toList();
    final needsAction = app.status == ApplicationStatus.documentsRequired;

    return ListView(
      padding: const EdgeInsets.all(AppDimensions.pagePadding),
      children: [
        // US-16: a clear red alert for rejected documents.
        if (rejected.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: AppDimensions.spaceMd),
            padding: const EdgeInsets.all(AppDimensions.spaceMd),
            decoration: BoxDecoration(
              color: AppColors.error,
              borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 36),
                const SizedBox(width: AppDimensions.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Action needed: ${rejected.length} document(s) rejected',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Read the staff note under each red document below, '
                        'then upload a new file for it.',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ProgressTracker(application: app),
        EstimatedCompletionCard(application: app),
        FinalDocumentCard(application: app),
        PaymentCard(application: app),
        FeedbackCard(application: app),
        DraftFormCard(application: app),
        if (app.status != ApplicationStatus.draft)
          Padding(
            padding: const EdgeInsets.only(bottom: AppDimensions.spaceMd),
            child: CustomButton(
              label: 'Message our staff',
              icon: Icons.chat_bubble_outline,
              isOutlined: true,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      MessageThreadScreen(applicationId: app.applicationId),
                ),
              ),
            ),
          ),
        ApplicationSummaryCards(application: app),
        DocumentListSection(
          applicationId: app.applicationId,
          // US-17: only rejected files can be replaced, and only now.
          allowReupload: needsAction,
        ),
        if (needsAction)
          SectionCard(
            title: 'Finished re-uploading?',
            children: [
              Text(
                rejected.isEmpty
                    ? 'Tell our staff that the new files are ready.'
                    : 'Replace every rejected file first. Your other files '
                          'stay as they are.',
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              CustomButton(
                label: 'Send for review',
                icon: Icons.send,
                isLoading: _sending,
                onPressed: rejected.isEmpty ? _sendBack : null,
              ),
            ],
          ),
        if (app.status == ApplicationStatus.draft) ...[
          const SizedBox(height: AppDimensions.spaceSm),
          CustomButton(
            label: 'Continue application',
            icon: Icons.edit_outlined,
            onPressed: () =>
                context.push(AppRoutes.applyForm(app.applicationId)),
          ),
        ],
      ],
    );
  }
}
