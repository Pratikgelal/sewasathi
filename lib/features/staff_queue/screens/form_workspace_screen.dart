import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../notifications/providers/notification_providers.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/section_card.dart';
import '../../application_intake/models/application_item.dart';
import '../../application_intake/models/prepared_form_schema.dart';
import '../../application_intake/providers/application_providers.dart';
import '../../application_intake/services/draft_form_service.dart';
import '../../document_preview/screens/document_preview_screen.dart';
import '../../document_upload/models/document_rules.dart';
import '../../document_upload/providers/document_providers.dart';

/// US-18: staff prepare the official form for the customer, and
/// US-19: upload the prepared draft so the customer can review it.
/// Only opens when every required document is verified.
class FormWorkspaceScreen extends ConsumerStatefulWidget {
  const FormWorkspaceScreen({super.key, required this.applicationId});

  final String applicationId;

  @override
  ConsumerState<FormWorkspaceScreen> createState() =>
      _FormWorkspaceScreenState();
}

class _FormWorkspaceScreenState extends ConsumerState<FormWorkspaceScreen> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {
    for (final f in PreparedFormSchema.fields) f.key: TextEditingController(),
  };
  bool _initialized = false;
  bool _saving = false;
  bool _uploading = false;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Saved values first, then the application answers, then the KYC copy.
  void _fill(ApplicationItem app) {
    if (_initialized) return;
    _initialized = true;
    for (final f in PreparedFormSchema.fields) {
      var value = app.preparedForm[f.key] ?? '';
      if (value.isEmpty && f.dataKey != null) {
        value = (app.applicationData[f.dataKey] ?? '').toString();
      }
      if (value.isEmpty && f.kycKey != null) {
        value = app.kycSnapshot[f.kycKey] ?? '';
      }
      _controllers[f.key]!.text = value;
    }
  }

  void _snack(String message, {bool error = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.error : AppColors.success,
      ),
    );
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      _snack('Please fill the highlighted fields.');
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(draftFormServiceProvider).savePreparedForm(
        widget.applicationId,
        {
          for (final f in PreparedFormSchema.fields)
            f.key: _controllers[f.key]!.text.trim(),
        },
      );
      if (mounted) _snack('Form details saved.', error: false);
    } catch (_) {
      if (mounted) _snack('Could not save. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _uploadDraft(ApplicationItem app) async {
    final file = await ref.read(uploadServiceProvider).pick();
    if (file == null) return;
    setState(() => _uploading = true);
    try {
      await ref
          .read(draftFormServiceProvider)
          .uploadDraft(application: app, file: file);
      await ref
          .read(notificationServiceProvider)
          .send(
            userId: app.customerId,
            title: 'Your form is ready to check',
            body:
                'Please open ${app.serviceName} and confirm your prepared form.',
            applicationId: app.applicationId,
          );
      if (mounted) {
        _snack(
          'Draft form uploaded. The customer can now check it.',
          error: false,
        );
      }
    } on DraftFormFailure catch (e) {
      if (mounted) _snack(e.message);
    } catch (_) {
      if (mounted) _snack('Could not upload. Please try again.');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appAsync = ref.watch(applicationProvider(widget.applicationId));
    final docs =
        ref.watch(applicationDocumentsProvider(widget.applicationId)).value ??
        const [];

    return Scaffold(
      appBar: AppBar(title: const Text('Form workspace')),
      body: appAsync.when(
        loading: () => const LoadingWidget(),
        error: (e, s) => const AppErrorWidget(
          message: 'We could not load this application.',
        ),
        data: (app) {
          if (app == null) {
            return const AppErrorWidget(message: 'Application not found.');
          }
          final verified = DocumentRules.allRequiredVerified(
            app.requiredDocuments.length,
            docs,
          );
          if (!verified) {
            return Padding(
              padding: const EdgeInsets.all(AppDimensions.pagePadding),
              child: Center(
                child: Text(
                  'Verify every required document first. The form workspace '
                  'opens after that.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
              ),
            );
          }
          _fill(app);

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(AppDimensions.pagePadding),
              children: [
                Text(app.serviceName, style: theme.textTheme.headlineMedium),
                const SizedBox(height: AppDimensions.spaceSm),
                const NoticeCard(
                  message:
                      'The details below come from the customer\'s KYC and '
                      'application. Check them against the documents, correct '
                      'anything, then copy them onto the official form.',
                ),
                const SizedBox(height: AppDimensions.spaceMd),
                SectionCard(
                  title: 'Official form details',
                  children: [
                    for (final f in PreparedFormSchema.fields) ...[
                      CustomTextField(
                        label: f.label,
                        controller: _controllers[f.key]!,
                        enabled: !_saving,
                        validator: f.isRequired
                            ? (v) => (v == null || v.trim().isEmpty)
                                  ? 'This field is required.'
                                  : null
                            : null,
                      ),
                      const SizedBox(height: AppDimensions.spaceMd),
                    ],
                    CustomButton(
                      label: 'Save form details',
                      icon: Icons.save_outlined,
                      isLoading: _saving,
                      onPressed: _save,
                    ),
                  ],
                ),
                SectionCard(
                  title: 'Draft form for the customer',
                  children: [
                    Text(
                      app.hasDraftForm
                          ? 'A draft is uploaded (${app.draftFormName ?? ''}). '
                                'Customer answer: ${_answerText(app)}'
                          : 'Upload the completed draft form (PDF, JPG or PNG, '
                                'up to 5 MB). The customer will check it and '
                                'confirm.',
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: AppDimensions.spaceMd),
                    if (app.hasDraftForm) ...[
                      CustomButton(
                        label: 'Open uploaded draft',
                        icon: Icons.visibility_outlined,
                        isOutlined: true,
                        onPressed: () => openDocumentPreview(
                          context,
                          storagePath: app.draftFormPath ?? '',
                          fileName: app.draftFormName ?? 'Draft form',
                        ),
                      ),
                      const SizedBox(height: AppDimensions.spaceSm),
                    ],
                    CustomButton(
                      label: app.hasDraftForm
                          ? 'Upload a new version'
                          : 'Upload draft form',
                      icon: Icons.upload_file,
                      isLoading: _uploading,
                      onPressed: () => _uploadDraft(app),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _answerText(ApplicationItem app) {
    switch (app.draftFormStatus) {
      case 'confirmed':
        return 'confirmed.';
      case 'correction_requested':
        return 'correction requested - "${app.draftFormRemark}".';
      default:
        return 'waiting.';
    }
  }
}
