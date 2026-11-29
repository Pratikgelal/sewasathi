import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../core/utils/validators.dart';
import '../../customer_dashboard/providers/customer_tab_provider.dart';
import '../../kyc/providers/kyc_providers.dart';
import '../models/application_item.dart';
import '../models/application_status.dart';
import '../providers/application_providers.dart';

/// Step 1 of applying: the application details form.
class ApplicationFormScreen extends ConsumerStatefulWidget {
  const ApplicationFormScreen({super.key, required this.applicationId});

  final String applicationId;

  @override
  ConsumerState<ApplicationFormScreen> createState() =>
      _ApplicationFormScreenState();
}

class _ApplicationFormScreenState extends ConsumerState<ApplicationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _office = TextEditingController();
  final _existingNumber = TextEditingController();
  final _purpose = TextEditingController();
  final _notes = TextEditingController();
  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _office.dispose();
    _existingNumber.dispose();
    _purpose.dispose();
    _notes.dispose();
    super.dispose();
  }

  /// Fills the form once: saved draft answers first, then the KYC details.
  void _fill(ApplicationItem app) {
    if (_initialized) return;
    _initialized = true;
    final kyc = ref.read(myKycProvider).value;
    final data = app.applicationData;
    String pick(String key, String fallback) {
      final saved = (data[key] ?? '').toString();
      return saved.isNotEmpty ? saved : fallback;
    }

    _name.text = pick('applicantName', kyc?.fullName ?? app.customerName);
    _phone.text = pick(
      'contactPhone',
      kyc?.field('phone') ?? app.customerPhone,
    );
    _office.text = pick(
      'preferredOffice',
      kyc?.field('permanentDistrict') ?? '',
    );
    _existingNumber.text = pick('existingDocumentNumber', '');
    _purpose.text = pick('purpose', '');
    _notes.text = pick('additionalNotes', '');
  }

  Map<String, dynamic> _collect() => {
    'applicantName': _name.text.trim(),
    'contactPhone': _phone.text.trim(),
    'preferredOffice': _office.text.trim(),
    'existingDocumentNumber': _existingNumber.text.trim(),
    'purpose': _purpose.text.trim(),
    'additionalNotes': _notes.text.trim(),
  };

  Future<bool> _persist() async {
    setState(() => _saving = true);
    try {
      await ref
          .read(applicationServiceProvider)
          .saveDraftData(widget.applicationId, _collect());
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save. Please try again.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _next() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (!await _persist() || !mounted) return;
    context.push(AppRoutes.applyDocuments(widget.applicationId));
  }

  Future<void> _saveDraft() async {
    FocusScope.of(context).unfocus();
    if (!await _persist() || !mounted) return;
    ref.read(customerTabProvider.notifier).set(2);
    context.go(AppRoutes.customerHome);
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'This field is required.' : null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appAsync = ref.watch(applicationProvider(widget.applicationId));
    // Wait for the KYC stream too, so the form can be pre-filled from it.
    final kycReady = ref.watch(myKycProvider).hasValue;

    return Scaffold(
      appBar: AppBar(title: const Text('Application form')),
      body: appAsync.when(
        loading: () => const LoadingWidget(),
        error: (e, s) => const AppErrorWidget(
          message: 'We could not load your application.',
        ),
        data: (app) {
          if (app == null) {
            return const AppErrorWidget(message: 'Application not found.');
          }
          if (app.status != ApplicationStatus.draft) {
            return Padding(
              padding: const EdgeInsets.all(AppDimensions.pagePadding),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'This application was already submitted.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppDimensions.spaceLg),
                  CustomButton(
                    label: 'View application',
                    onPressed: () => context.go(
                      AppRoutes.applicationTracking(app.applicationId),
                    ),
                  ),
                ],
              ),
            );
          }
          if (!kycReady) return const LoadingWidget();
          _fill(app);

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(AppDimensions.pagePadding),
              children: [
                Text(app.serviceName, style: theme.textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  'Step 1 of 3 - Your details',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppDimensions.spaceLg),
                CustomTextField(
                  label: 'Applicant full name',
                  controller: _name,
                  validator: Validators.fullName,
                  textCapitalization: TextCapitalization.words,
                  prefixIcon: Icons.person_outline,
                  enabled: !_saving,
                ),
                const SizedBox(height: AppDimensions.spaceMd),
                CustomTextField(
                  label: 'Contact phone',
                  controller: _phone,
                  validator: Validators.phone,
                  keyboardType: TextInputType.phone,
                  prefixIcon: Icons.phone_outlined,
                  enabled: !_saving,
                ),
                const SizedBox(height: AppDimensions.spaceMd),
                CustomTextField(
                  label: 'Preferred government office / district',
                  hint: 'e.g. Kathmandu',
                  controller: _office,
                  validator: _required,
                  textCapitalization: TextCapitalization.words,
                  prefixIcon: Icons.location_city_outlined,
                  enabled: !_saving,
                ),
                const SizedBox(height: AppDimensions.spaceMd),
                CustomTextField(
                  label: 'Existing document number (if any)',
                  hint: 'e.g. old passport or PAN number',
                  controller: _existingNumber,
                  prefixIcon: Icons.numbers,
                  enabled: !_saving,
                ),
                const SizedBox(height: AppDimensions.spaceMd),
                CustomTextField(
                  label: 'Purpose of application',
                  hint: 'Why do you need this service?',
                  controller: _purpose,
                  validator: _required,
                  maxLines: 3,
                  enabled: !_saving,
                ),
                const SizedBox(height: AppDimensions.spaceMd),
                CustomTextField(
                  label: 'Additional notes (optional)',
                  controller: _notes,
                  maxLines: 3,
                  enabled: !_saving,
                ),
                const SizedBox(height: AppDimensions.spaceLg),
                CustomButton(
                  label: 'Next: upload documents',
                  icon: Icons.arrow_forward,
                  isLoading: _saving,
                  onPressed: _next,
                ),
                const SizedBox(height: AppDimensions.spaceMd),
                CustomButton(
                  label: 'Save as draft and exit',
                  icon: Icons.save_outlined,
                  isOutlined: true,
                  onPressed: _saving ? null : _saveDraft,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
