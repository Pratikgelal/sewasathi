import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_dropdown.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../access_control/providers/access_providers.dart';
import '../../authentication/models/app_user.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../document_preview/screens/document_preview_screen.dart';
import '../../document_upload/providers/document_providers.dart';
import '../../document_upload/services/upload_service.dart';
import '../../document_upload/validators/file_validator.dart';
import '../models/kyc_schema.dart';
import '../models/kyc_submission.dart';
import '../providers/kyc_providers.dart';
import '../services/kyc_service.dart';
import '../widgets/kyc_details_view.dart';
import '../widgets/kyc_status_chip.dart';

/// Customer KYC: shows the form, or the status when already submitted.
class KycScreen extends ConsumerStatefulWidget {
  const KycScreen({super.key});

  @override
  ConsumerState<KycScreen> createState() => _KycScreenState();
}

class _KycScreenState extends ConsumerState<KycScreen> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {
    for (final f in KycSchema.fields) f.key: TextEditingController(),
  };
  final Map<String, PickedDocument> _picked = {};
  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Fills the form once: earlier KYC data first, then the profile.
  void _initControllers(KycSubmission? kyc, AppUser? profile) {
    if (_initialized) return;
    _initialized = true;
    for (final f in KycSchema.fields) {
      var value = kyc?.field(f.key) ?? '';
      if (value.isEmpty) {
        switch (f.key) {
          case 'fullName':
            value = profile?.fullName ?? '';
          case 'phone':
            value = profile?.phoneNumber ?? '';
          case 'email':
            value = profile?.email ?? '';
          case 'nationality':
            value = 'Nepali';
        }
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

  Future<void> _pickDate(KycField field) async {
    final now = DateTime.now();
    final current = DateTime.tryParse(_controllers[field.key]!.text);
    final picked = await showDatePicker(
      context: context,
      initialDate:
          current ??
          (field.key == 'dateOfBirth'
              ? DateTime(now.year - 25, now.month, now.day)
              : now),
      firstDate: DateTime(1920),
      lastDate: now,
    );
    if (picked != null) {
      setState(() => _controllers[field.key]!.text = Helpers.isoDate(picked));
    }
  }

  Future<void> _pickFile(KycDocumentDef doc) async {
    final file = await ref.read(uploadServiceProvider).pick();
    if (file == null) return;
    final check = await FileValidator.validate(file);
    if (!mounted) return;
    if (!check.isValid) {
      _snack(check.error ?? FileValidator.unsupportedMessage);
      return;
    }
    setState(() => _picked[doc.key] = file);
  }

  Future<void> _submit(KycSubmission? kyc) async {
    FocusScope.of(context).unfocus();
    final valid = _formKey.currentState!.validate();
    final missing = KycSchema.documents
        .where(
          (d) =>
              !_picked.containsKey(d.key) &&
              (kyc?.documentPaths[d.key] ?? '').isEmpty,
        )
        .toList();

    if (!valid) {
      _snack('Please fix the highlighted fields.');
      return;
    }
    if (missing.isNotEmpty) {
      _snack('Please choose: ${missing.map((d) => d.label).join(', ')}.');
      return;
    }
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;

    setState(() => _saving = true);
    try {
      await ref
          .read(kycServiceProvider)
          .submit(
            uid: uid,
            fields: {
              for (final f in KycSchema.fields)
                f.key: _controllers[f.key]!.text.trim(),
            },
            newFiles: Map<String, PickedDocument>.of(_picked),
            existingPaths: kyc?.documentPaths ?? <String, String>{},
          );
      _picked.clear();
      if (mounted) {
        _snack('KYC submitted. We will review it soon.', error: false);
      }
    } on KycFailure catch (e) {
      if (mounted) _snack(e.message);
    } catch (_) {
      if (mounted) _snack('Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final kycAsync = ref.watch(myKycProvider);
    final profile = ref.watch(userProfileProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('KYC verification')),
      body: kycAsync.when(
        loading: () => const LoadingWidget(),
        error: (e, s) => AppErrorWidget(
          message: 'We could not load your KYC.',
          onRetry: () => ref.invalidate(myKycProvider),
        ),
        data: (kyc) {
          final status = kyc?.status ?? KycStatus.notSubmitted;
          if (kyc != null &&
              (status == KycStatus.pending || status == KycStatus.verified)) {
            return _buildStatusView(kyc);
          }
          _initControllers(kyc, profile);
          return _buildForm(kyc);
        },
      ),
    );
  }

  Widget _buildStatusView(KycSubmission kyc) {
    final theme = Theme.of(context);
    final verified = kyc.status == KycStatus.verified;

    return ListView(
      padding: const EdgeInsets.all(AppDimensions.pagePadding),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                verified ? 'You are verified' : 'Your KYC is under review',
                style: theme.textTheme.headlineMedium,
              ),
            ),
            KycStatusChip(status: kyc.status),
          ],
        ),
        const SizedBox(height: AppDimensions.spaceSm),
        NoticeCard(
          message: verified
              ? 'Your identity is verified. You can now apply for services.'
              : 'We are checking your details. This screen updates by itself '
                    'when the review is finished.',
          icon: verified ? Icons.verified : Icons.hourglass_top,
          color: verified ? AppColors.success : AppColors.primary,
        ),
        const SizedBox(height: AppDimensions.spaceMd),
        Text(
          'Submitted: ${Helpers.formatDateTime(kyc.submittedAt)}',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppDimensions.spaceMd),
        KycDetailsView(kyc: kyc),
      ],
    );
  }

  Widget _buildForm(KycSubmission? kyc) {
    final theme = Theme.of(context);
    final rejected = kyc?.status == KycStatus.rejected;
    final remark = (kyc?.reviewRemark ?? '').trim();

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(AppDimensions.pagePadding),
        children: [
          Text('Verify your identity', style: theme.textTheme.headlineMedium),
          const SizedBox(height: AppDimensions.spaceSm),
          Text(
            'Fill in your details exactly as on your citizenship certificate. '
            'You only need to do this once.',
            style: theme.textTheme.bodyLarge,
          ),
          if (rejected) ...[
            const SizedBox(height: AppDimensions.spaceMd),
            NoticeCard(
              message: remark.isEmpty
                  ? 'Your KYC was not accepted. Please correct it and submit again.'
                  : 'Your KYC was not accepted. Reason: $remark',
              icon: Icons.cancel_outlined,
              color: AppColors.error,
            ),
          ],
          for (final section in KycSchema.sections) ...[
            const SizedBox(height: AppDimensions.spaceLg),
            Text(section, style: theme.textTheme.titleLarge),
            const SizedBox(height: AppDimensions.spaceMd),
            for (final field in KycSchema.fields.where(
              (f) => f.section == section,
            )) ...[
              _buildField(field),
              const SizedBox(height: AppDimensions.spaceMd),
            ],
          ],
          const SizedBox(height: AppDimensions.spaceSm),
          Text('Documents', style: theme.textTheme.titleLarge),
          const SizedBox(height: AppDimensions.spaceSm),
          Text(
            'Upload a clear PDF, JPG or PNG (up to 5 MB each).',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppDimensions.spaceMd),
          for (final doc in KycSchema.documents) ...[
            _buildDocTile(doc, kyc),
            const SizedBox(height: AppDimensions.spaceMd),
          ],
          const SizedBox(height: AppDimensions.spaceMd),
          CustomButton(
            label: rejected ? 'Submit again' : 'Submit KYC',
            icon: Icons.verified_user_outlined,
            isLoading: _saving,
            onPressed: () => _submit(kyc),
          ),
          const SizedBox(height: AppDimensions.spaceLg),
        ],
      ),
    );
  }

  Widget _buildField(KycField f) {
    final controller = _controllers[f.key]!;
    String? requiredCheck(String? v) =>
        f.isRequired && (v == null || v.trim().isEmpty)
        ? 'This field is required.'
        : null;

    switch (f.type) {
      case KycFieldType.dropdown:
        return CustomDropdown(
          label: f.label,
          items: f.options,
          value: controller.text.isEmpty ? null : controller.text,
          enabled: !_saving,
          onChanged: (v) => controller.text = v ?? '',
          validator: requiredCheck,
        );
      case KycFieldType.date:
        return CustomTextField(
          label: f.label,
          controller: controller,
          hint: 'Tap to choose a date',
          readOnly: true,
          suffixIcon: Icons.calendar_today_outlined,
          onTap: () => _pickDate(f),
          validator: requiredCheck,
          enabled: !_saving,
        );
      case KycFieldType.phone:
        return CustomTextField(
          label: f.label,
          controller: controller,
          hint: '98XXXXXXXX',
          keyboardType: TextInputType.phone,
          validator: Validators.phone,
          enabled: !_saving,
        );
      case KycFieldType.email:
        return CustomTextField(
          label: f.label,
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          validator: Validators.email,
          enabled: !_saving,
        );
      case KycFieldType.number:
        return CustomTextField(
          label: f.label,
          controller: controller,
          hint: 'e.g. 5',
          keyboardType: TextInputType.number,
          validator: (v) => RegExp(r'^\d{1,2}$').hasMatch((v ?? '').trim())
              ? null
              : 'Enter the ward number, e.g. 5.',
          enabled: !_saving,
        );
      case KycFieldType.multiline:
        return CustomTextField(
          label: f.label,
          controller: controller,
          maxLines: 3,
          validator: requiredCheck,
          enabled: !_saving,
        );
      case KycFieldType.text:
        return CustomTextField(
          label: f.label,
          controller: controller,
          hint: f.hint,
          textCapitalization: TextCapitalization.words,
          validator: requiredCheck,
          enabled: !_saving,
        );
    }
  }

  Widget _buildDocTile(KycDocumentDef doc, KycSubmission? kyc) {
    final theme = Theme.of(context);
    final picked = _picked[doc.key];
    final existing = kyc?.documentPaths[doc.key] ?? '';
    final hasFile = picked != null || existing.isNotEmpty;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  hasFile ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: hasFile ? AppColors.success : AppColors.textSecondary,
                ),
                const SizedBox(width: AppDimensions.spaceSm),
                Expanded(
                  child: Text(doc.label, style: theme.textTheme.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceSm),
            Text(
              picked != null
                  ? '${picked.name} (${Helpers.formatBytes(picked.sizeBytes)})'
                  : (existing.isNotEmpty
                        ? 'Already uploaded'
                        : 'No file chosen yet.'),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppDimensions.spaceSm),
            Wrap(
              spacing: AppDimensions.spaceSm,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, AppDimensions.minTouchTarget),
                  ),
                  onPressed: _saving ? null : () => _pickFile(doc),
                  icon: const Icon(Icons.upload_file),
                  label: Text(hasFile ? 'Change file' : 'Choose file'),
                ),
                if (picked == null && existing.isNotEmpty)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, AppDimensions.minTouchTarget),
                    ),
                    onPressed: () => openDocumentPreview(
                      context,
                      storagePath: existing,
                      fileName: doc.label,
                    ),
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('Preview'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
