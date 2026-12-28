import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../auto_assignment/models/staff_workload.dart';
import '../../auto_assignment/providers/assignment_providers.dart';
import '../../document_upload/providers/document_providers.dart';
import '../../document_upload/widgets/document_list_section.dart';
import '../models/application_status.dart';
import '../providers/application_providers.dart';
import '../widgets/application_summary_cards.dart';
import '../../audit/providers/audit_providers.dart';

/// Step 3 of applying: check everything, then submit.
class ApplicationReviewScreen extends ConsumerStatefulWidget {
  const ApplicationReviewScreen({super.key, required this.applicationId});

  final String applicationId;

  @override
  ConsumerState<ApplicationReviewScreen> createState() =>
      _ApplicationReviewScreenState();
}

class _ApplicationReviewScreenState
    extends ConsumerState<ApplicationReviewScreen> {
  bool _agreed = false;
  bool _submitting = false;

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      // US-11: saves the submission and assigns the least-busy staff member.
      await ref
          .read(assignmentServiceProvider)
          .submitApplication(widget.applicationId);
      await ref
          .read(auditLoggerProvider)
          .log(
            action: 'application_submitted',
            details: 'Application submitted.',
            applicationId: widget.applicationId,
          );
      if (mounted) context.go(AppRoutes.applyDone(widget.applicationId));
    } on AssignmentFailure catch (e) {
      if (mounted) _snack(e.message);
    } catch (_) {
      if (mounted) _snack('Could not submit. Please try again.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appAsync = ref.watch(applicationProvider(widget.applicationId));
    final docs = ref.watch(applicationDocumentsProvider(widget.applicationId));

    return Scaffold(
      appBar: AppBar(title: const Text('Review and submit')),
      body: appAsync.when(
        loading: () => const LoadingWidget(),
        error: (e, s) => const AppErrorWidget(
          message: 'We could not load your application.',
        ),
        data: (app) {
          if (app == null) {
            return const AppErrorWidget(message: 'Application not found.');
          }
          final uploaded = (docs.value ?? const [])
              .map((d) => d.slotKey)
              .toSet();
          final missing = [
            for (var i = 0; i < app.requiredDocuments.length; i++)
              if (!uploaded.contains('slot_$i')) app.requiredDocuments[i],
          ];
          final canSubmit =
              app.status == ApplicationStatus.draft &&
              missing.isEmpty &&
              _agreed &&
              !_submitting;

          return ListView(
            padding: const EdgeInsets.all(AppDimensions.pagePadding),
            children: [
              Text(
                'Step 3 of 3 - Check and submit',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              ApplicationSummaryCards(application: app),
              DocumentListSection(applicationId: app.applicationId),
              if (missing.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppDimensions.spaceMd),
                  child: NoticeCard(
                    message: 'Missing documents: ${missing.join(', ')}.',
                    icon: Icons.warning_amber_rounded,
                    color: AppColors.warning,
                  ),
                ),
              CheckboxListTile(
                value: _agreed,
                onChanged: _submitting
                    ? null
                    : (v) => setState(() => _agreed = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.primary,
                title: Text(
                  'I confirm that the details and documents are correct.',
                  style: theme.textTheme.bodyLarge,
                ),
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              CustomButton(
                label: 'Submit application',
                icon: Icons.send,
                isLoading: _submitting,
                onPressed: canSubmit ? _submit : null,
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              CustomButton(
                label: 'Back to documents',
                icon: Icons.arrow_back,
                isOutlined: true,
                onPressed: _submitting ? null : () => context.pop(),
              ),
            ],
          );
        },
      ),
    );
  }
}
