import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../shared/widgets/section_card.dart';
import '../../application_intake/providers/application_providers.dart';
import '../../application_intake/widgets/application_summary_cards.dart';
import '../../application_intake/widgets/progress_tracker.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../document_upload/models/document_rules.dart';
import '../../document_upload/providers/document_providers.dart';
import '../../document_upload/widgets/document_list_section.dart';
import '../../messaging/screens/message_thread_screen.dart';
import '../widgets/completion_card.dart';
import '../widgets/milestone_card.dart';
import '../widgets/status_update_card.dart';
import 'document_review_screen.dart';
import 'form_workspace_screen.dart';

/// Staff view of one assigned application.
class StaffApplicationDetailsScreen extends ConsumerWidget {
  const StaffApplicationDetailsScreen({super.key, required this.applicationId});

  final String applicationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appAsync = ref.watch(applicationProvider(applicationId));
    final uid = ref.watch(authStateProvider).value?.uid ?? '';
    final docs =
        ref.watch(applicationDocumentsProvider(applicationId)).value ??
        const [];

    return Scaffold(
      appBar: AppBar(title: const Text('Application details')),
      body: appAsync.when(
        loading: () => const LoadingWidget(),
        error: (e, s) => const AppErrorWidget(
          message: 'We could not load this application.',
        ),
        data: (app) {
          if (app == null) {
            return const AppErrorWidget(message: 'Application not found.');
          }
          final allVerified = DocumentRules.allRequiredVerified(
            app.requiredDocuments.length,
            docs,
          );

          return ListView(
            padding: const EdgeInsets.all(AppDimensions.pagePadding),
            children: [
              ProgressTracker(application: app),
              ApplicationSummaryCards(
                application: app,
                showCustomer: true,
                showPriority: true,
              ),
              DocumentListSection(
                applicationId: app.applicationId,
                title: 'Documents',
              ),
              SectionCard(
                title: 'Review and prepare',
                children: [
                  CustomButton(
                    label: 'Review documents (split view)',
                    icon: Icons.vertical_split_outlined,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => DocumentReviewScreen(
                          applicationId: app.applicationId,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spaceSm),
                  CustomButton(
                    label: 'Open form workspace',
                    icon: Icons.description_outlined,
                    isOutlined: true,
                    onPressed: allVerified
                        ? () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => FormWorkspaceScreen(
                                applicationId: app.applicationId,
                              ),
                            ),
                          )
                        : null,
                  ),
                  if (!allVerified)
                    Padding(
                      padding: const EdgeInsets.only(
                        top: AppDimensions.spaceSm,
                      ),
                      child: Text(
                        'The form workspace opens after every required '
                        'document is verified.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                ],
              ),
              CustomButton(
                label: 'Customer messages',
                icon: Icons.chat_bubble_outline,
                isOutlined: true,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        MessageThreadScreen(applicationId: app.applicationId),
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              MilestoneCard(application: app, allDocsVerified: allVerified),
              CompletionCard(application: app, staffId: uid),
              StatusUpdateCard(
                key: ValueKey(app.status),
                application: app,
                staffId: uid,
              ),
            ],
          );
        },
      ),
    );
  }
}
