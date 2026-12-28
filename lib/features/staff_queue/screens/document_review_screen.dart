import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../notifications/providers/notification_providers.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../application_intake/models/application_item.dart';
import '../../application_intake/models/application_status.dart';
import '../../application_intake/providers/application_providers.dart';
import '../../application_intake/services/application_service.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../document_preview/widgets/document_viewer_pane.dart';
import '../../document_upload/models/application_document.dart';
import '../../document_upload/providers/document_providers.dart';
import '../../document_upload/widgets/verification_badge.dart';
import '../models/remark_templates.dart';
import '../../audit/providers/audit_providers.dart';

/// US-13: split-screen document review. The document is on one side (top in
/// portrait, left in landscape) with zoom and rotate; the decision panel is
/// on the other. US-14/15/35: verify or reject each file with a remark.
class DocumentReviewScreen extends ConsumerStatefulWidget {
  const DocumentReviewScreen({super.key, required this.applicationId});

  final String applicationId;

  @override
  ConsumerState<DocumentReviewScreen> createState() =>
      _DocumentReviewScreenState();
}

class _DocumentReviewScreenState extends ConsumerState<DocumentReviewScreen> {
  String? _selectedSlot;
  final _remark = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _remark.dispose();
    super.dispose();
  }

  void _snack(String message, {bool error = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.error : AppColors.success,
      ),
    );
  }

  Future<void> _review(
    ApplicationItem app,
    List<ApplicationDocument> docs,
    ApplicationDocument doc, {
    required bool verified,
  }) async {
    if (!verified && _remark.text.trim().isEmpty) {
      _snack('Please write what is wrong, or pick a template.');
      return;
    }
    final staffId = ref.read(authStateProvider).value?.uid ?? '';
    final remark = _remark.text.trim();

    setState(() => _busy = true);
    try {
      await ref
          .read(documentServiceProvider)
          .review(
            applicationId: widget.applicationId,
            slotKey: doc.slotKey,
            verified: verified,
            remark: remark,
            staffId: staffId,
          );

      // Keep the application status in step, so the customer is told what
      // to do: a rejected file switches the application to
      // "Documents Required" (this also unlocks the re-upload).
      final service = ref.read(applicationServiceProvider);
      if (!verified &&
          app.status.staffNext.contains(ApplicationStatus.documentsRequired)) {
        await service.updateStatus(
          applicationId: app.applicationId,
          staffId: staffId,
          next: ApplicationStatus.documentsRequired,
          remarks: remark,
        );
      } else if (verified && app.status == ApplicationStatus.assigned) {
        await service.updateStatus(
          applicationId: app.applicationId,
          staffId: staffId,
          next: ApplicationStatus.underReview,
        );
      }

      await ref
          .read(auditLoggerProvider)
          .log(
            action: 'document_reviewed',
            details:
                '${doc.slotLabel}: ${verified ? 'verified' : 'rejected'}${remark.isEmpty ? '' : ' - $remark'}',
            applicationId: app.applicationId,
          );
      await ref
          .read(notificationServiceProvider)
          .send(
            userId: app.customerId,
            title: verified ? 'Document verified' : 'Document rejected',
            body: verified
                ? '${doc.slotLabel} was verified.'
                : '${doc.slotLabel} was rejected. $remark',
            applicationId: app.applicationId,
            type: 'document',
          );
      _remark.clear();
      final next = docs
          .where(
            (d) =>
                d.slotKey != doc.slotKey &&
                d.verification == DocVerification.pending,
          )
          .firstOrNull;
      if (mounted) {
        setState(() => _selectedSlot = next?.slotKey ?? doc.slotKey);
        _snack(
          verified
              ? 'Marked as verified.'
              : 'Rejected. The customer will see your note.',
          error: false,
        );
      }
    } on ApplicationFailure catch (e) {
      if (mounted) _snack(e.message);
    } catch (_) {
      if (mounted) _snack('Could not save. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appAsync = ref.watch(applicationProvider(widget.applicationId));
    final docsAsync = ref.watch(
      applicationDocumentsProvider(widget.applicationId),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Review documents')),
      body: appAsync.when(
        loading: () => const LoadingWidget(),
        error: (e, s) => const AppErrorWidget(
          message: 'We could not load this application.',
        ),
        data: (app) {
          if (app == null) {
            return const AppErrorWidget(message: 'Application not found.');
          }
          return docsAsync.when(
            loading: () => const LoadingWidget(),
            error: (e, s) => const AppErrorWidget(
              message: 'We could not load the documents.',
            ),
            data: (docs) {
              if (docs.isEmpty) {
                return const EmptyStateWidget(
                  icon: Icons.folder_off_outlined,
                  title: 'No documents',
                  message: 'The customer has not uploaded any documents.',
                );
              }
              final doc =
                  docs.where((d) => d.slotKey == _selectedSlot).firstOrNull ??
                  docs.first;

              final viewer = DocumentViewerPane(
                key: ValueKey(doc.storagePath),
                storagePath: doc.storagePath,
                fileName: doc.fileName,
              );
              final panel = _DecisionPanel(
                docs: docs,
                selected: doc,
                remarkController: _remark,
                busy: _busy,
                canDecide: app.status.isActiveWork,
                onSelect: (d) => setState(() {
                  _selectedSlot = d.slotKey;
                  _remark.clear();
                }),
                onVerify: () => _review(app, docs, doc, verified: true),
                onReject: () => _review(app, docs, doc, verified: false),
              );

              return OrientationBuilder(
                builder: (context, orientation) {
                  if (orientation == Orientation.landscape) {
                    return Row(
                      children: [
                        Expanded(flex: 3, child: viewer),
                        Expanded(flex: 2, child: panel),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      Expanded(flex: 5, child: viewer),
                      Expanded(flex: 5, child: panel),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _DecisionPanel extends StatelessWidget {
  const _DecisionPanel({
    required this.docs,
    required this.selected,
    required this.remarkController,
    required this.busy,
    required this.canDecide,
    required this.onSelect,
    required this.onVerify,
    required this.onReject,
  });

  final List<ApplicationDocument> docs;
  final ApplicationDocument selected;
  final TextEditingController remarkController;
  final bool busy;
  final bool canDecide;
  final ValueChanged<ApplicationDocument> onSelect;
  final VoidCallback onVerify;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: ListView(
        padding: const EdgeInsets.all(AppDimensions.spaceMd),
        children: [
          Wrap(
            spacing: AppDimensions.spaceSm,
            runSpacing: AppDimensions.spaceSm,
            children: [
              for (final d in docs)
                ChoiceChip(
                  selected: d.slotKey == selected.slotKey,
                  showCheckmark: false,
                  avatar: Icon(
                    d.verification.icon,
                    size: 18,
                    color: d.verification.color,
                  ),
                  label: Text(d.slotLabel, overflow: TextOverflow.ellipsis),
                  onSelected: (_) => onSelect(d),
                ),
            ],
          ),
          const SizedBox(height: AppDimensions.spaceMd),
          Text(selected.slotLabel, style: theme.textTheme.titleLarge),
          Text(selected.fileName, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppDimensions.spaceSm),
          VerificationBadge(status: selected.verification),
          if (selected.isRejected && selected.rejectionRemark.isNotEmpty) ...[
            const SizedBox(height: AppDimensions.spaceSm),
            Text(
              'Your note: ${selected.rejectionRemark}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.error,
              ),
            ),
          ],
          const SizedBox(height: AppDimensions.spaceMd),
          if (!canDecide)
            Text(
              'This application is not open for review any more.',
              style: theme.textTheme.bodyLarge,
            )
          else ...[
            TextField(
              controller: remarkController,
              maxLines: 3,
              enabled: !busy,
              style: theme.textTheme.bodyLarge,
              decoration: const InputDecoration(
                hintText: 'Note for the customer (needed to reject)',
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSm),
            Text('Quick notes', style: theme.textTheme.bodyMedium),
            const SizedBox(height: AppDimensions.spaceXs),
            Wrap(
              spacing: AppDimensions.spaceSm,
              runSpacing: AppDimensions.spaceSm,
              children: [
                for (final template in RemarkTemplates.all)
                  ActionChip(
                    label: Text(template),
                    onPressed: busy
                        ? null
                        : () => remarkController.text = template,
                  ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceMd),
            CustomButton(
              label: 'Verify this document',
              icon: Icons.verified,
              isLoading: busy,
              onPressed: onVerify,
            ),
            const SizedBox(height: AppDimensions.spaceSm),
            CustomButton(
              label: 'Reject this document',
              icon: Icons.cancel_outlined,
              isOutlined: true,
              onPressed: busy ? null : onReject,
            ),
          ],
        ],
      ),
    );
  }
}
