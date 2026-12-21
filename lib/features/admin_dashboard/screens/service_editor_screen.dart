import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_dropdown.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../shared/widgets/section_card.dart';
import '../../service_catalog/models/service_category.dart';
import '../../service_catalog/models/service_item.dart';
import '../../service_catalog/providers/service_providers.dart';
import '../../service_catalog/services/service_repository.dart';
import '../widgets/string_list_editor.dart';
import '../../audit/providers/audit_providers.dart';

/// US-27: add a service, or edit its details, document checklist and fees.
/// [serviceId] is "new" to add one.
class ServiceEditorScreen extends ConsumerStatefulWidget {
  const ServiceEditorScreen({super.key, required this.serviceId});

  final String serviceId;

  @override
  ConsumerState<ServiceEditorScreen> createState() =>
      _ServiceEditorScreenState();
}

class _ServiceEditorScreenState extends ConsumerState<ServiceEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _govFee = TextEditingController(text: '0');
  final _serviceFee = TextEditingController(text: '0');
  final _extraFee = TextEditingController(text: '0');
  final _expressFee = TextEditingController(text: '0');
  final _standardDays = TextEditingController(text: '0');
  final _expressDays = TextEditingController(text: '0');
  final List<TextEditingController> _docs = [];
  final List<TextEditingController> _instructions = [];
  final List<TextEditingController> _notes = [];
  ServiceCategory _category = ServiceCategory.pan;
  bool _active = true;
  bool _illustrative = true;
  bool _initialized = false;
  bool _saving = false;

  bool get _isNew => widget.serviceId == 'new';

  @override
  void dispose() {
    for (final c in [
      _title,
      _description,
      _govFee,
      _serviceFee,
      _extraFee,
      _expressFee,
      _standardDays,
      _expressDays,
    ]) {
      c.dispose();
    }
    for (final c in [..._docs, ..._instructions, ..._notes]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(ServiceItem? s) {
    if (_initialized) return;
    _initialized = true;
    if (s != null) {
      _title.text = s.title;
      _description.text = s.description;
      _govFee.text = '${s.governmentFee}';
      _serviceFee.text = '${s.serviceFee}';
      _extraFee.text = '${s.additionalCharges}';
      _expressFee.text = '${s.expressSurcharge}';
      _standardDays.text = '${s.standardDays}';
      _expressDays.text = '${s.expressDays}';
      _category = s.category;
      _active = s.isActive;
      _illustrative = s.isIllustrative;
    }
    for (final line in s?.requiredDocuments ?? const <String>[]) {
      _docs.add(TextEditingController(text: line));
    }
    for (final line in s?.instructions ?? const <String>[]) {
      _instructions.add(TextEditingController(text: line));
    }
    for (final line in s?.importantNotes ?? const <String>[]) {
      _notes.add(TextEditingController(text: line));
    }
    if (_docs.isEmpty) _docs.add(TextEditingController());
  }

  List<String> _lines(List<TextEditingController> list) => [
    for (final c in list)
      if (c.text.trim().isNotEmpty) c.text.trim(),
  ];

  void _snack(String message, {bool error = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.error : AppColors.success,
      ),
    );
  }

  String? _fee(String? v) {
    final n = int.tryParse((v ?? '').trim());
    return (n == null || n < 0) ? 'Enter a whole number, 0 or more.' : null;
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final docs = _lines(_docs);
    if (docs.isEmpty) {
      _snack('Add at least one required document.');
      return;
    }

    setState(() => _saving = true);
    try {
      await ref
          .read(serviceRepositoryProvider)
          .saveService(
            ServiceItem(
              serviceId: _isNew
                  ? ServiceRepository.newServiceId()
                  : widget.serviceId,
              title: _title.text.trim(),
              category: _category,
              description: _description.text.trim(),
              requiredDocuments: docs,
              instructions: _lines(_instructions),
              importantNotes: _lines(_notes),
              governmentFee: int.parse(_govFee.text.trim()),
              serviceFee: int.parse(_serviceFee.text.trim()),
              additionalCharges: int.parse(_extraFee.text.trim()),
              isActive: _active,
              isIllustrative: _illustrative,
              expressSurcharge: int.parse(_expressFee.text.trim()),
              standardDays: int.parse(_standardDays.text.trim()),
              expressDays: int.parse(_expressDays.text.trim()),
            ),
          );
      await ref
          .read(auditLoggerProvider)
          .log(
            action: 'service_saved',
            details: '${_title.text.trim()} was saved.',
          );
      if (!mounted) return;
      _snack('Service saved. Customers see the change now.', error: false);
      context.pop();
    } catch (_) {
      if (mounted) _snack('Could not save. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final servicesAsync = ref.watch(adminServicesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(_isNew ? 'Add service' : 'Edit service')),
      body: servicesAsync.when(
        loading: () => const LoadingWidget(),
        error: (e, s) =>
            const Center(child: Text('Could not load the service.')),
        data: (list) {
          final existing = list
              .where((s) => s.serviceId == widget.serviceId)
              .firstOrNull;
          _fill(existing);

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(AppDimensions.pagePadding),
              children: [
                SectionCard(
                  title: 'Service details',
                  children: [
                    CustomTextField(
                      label: 'Service name',
                      controller: _title,
                      textCapitalization: TextCapitalization.words,
                      validator: (v) => (v == null || v.trim().length < 3)
                          ? 'Enter the service name.'
                          : null,
                      enabled: !_saving,
                    ),
                    const SizedBox(height: AppDimensions.spaceMd),
                    CustomDropdown(
                      label: 'Category',
                      items: [for (final c in ServiceCategory.values) c.title],
                      value: _category.title,
                      onChanged: (v) {
                        final match = ServiceCategory.values
                            .where((c) => c.title == v)
                            .firstOrNull;
                        if (match != null) setState(() => _category = match);
                      },
                    ),
                    const SizedBox(height: AppDimensions.spaceMd),
                    CustomTextField(
                      label: 'Description',
                      controller: _description,
                      maxLines: 3,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Enter a short description.'
                          : null,
                      enabled: !_saving,
                    ),
                  ],
                ),
                SectionCard(
                  title: 'Document checklist',
                  children: [
                    StringListEditor(
                      title: 'Required documents',
                      hint: 'e.g. Citizenship certificate',
                      controllers: _docs,
                      onAdd: () =>
                          setState(() => _docs.add(TextEditingController())),
                      onRemove: (i) =>
                          setState(() => _docs.removeAt(i).dispose()),
                    ),
                    const SizedBox(height: AppDimensions.spaceMd),
                    StringListEditor(
                      title: 'Additional instructions',
                      hint: 'e.g. Upload clear photos',
                      controllers: _instructions,
                      onAdd: () => setState(
                        () => _instructions.add(TextEditingController()),
                      ),
                      onRemove: (i) =>
                          setState(() => _instructions.removeAt(i).dispose()),
                    ),
                    const SizedBox(height: AppDimensions.spaceMd),
                    StringListEditor(
                      title: 'Important notes',
                      hint: 'e.g. Rules can differ by office',
                      controllers: _notes,
                      onAdd: () =>
                          setState(() => _notes.add(TextEditingController())),
                      onRemove: (i) =>
                          setState(() => _notes.removeAt(i).dispose()),
                    ),
                  ],
                ),
                SectionCard(
                  title: 'Fees (NPR)',
                  children: [
                    CustomTextField(
                      label: 'Official government fee',
                      controller: _govFee,
                      keyboardType: TextInputType.number,
                      validator: _fee,
                      enabled: !_saving,
                    ),
                    const SizedBox(height: AppDimensions.spaceMd),
                    CustomTextField(
                      label: 'SewaSathi service fee',
                      controller: _serviceFee,
                      keyboardType: TextInputType.number,
                      validator: _fee,
                      enabled: !_saving,
                    ),
                    const SizedBox(height: AppDimensions.spaceMd),
                    CustomTextField(
                      label: 'Additional charges',
                      controller: _extraFee,
                      keyboardType: TextInputType.number,
                      validator: _fee,
                      enabled: !_saving,
                    ),
                  ],
                ),
                SectionCard(
                  title: 'Express option (optional)',
                  children: [
                    CustomTextField(
                      label: 'Express extra fee (0 = no express option)',
                      controller: _expressFee,
                      keyboardType: TextInputType.number,
                      validator: _fee,
                      enabled: !_saving,
                    ),
                    const SizedBox(height: AppDimensions.spaceMd),
                    CustomTextField(
                      label: 'Standard processing days',
                      controller: _standardDays,
                      keyboardType: TextInputType.number,
                      validator: _fee,
                      enabled: !_saving,
                    ),
                    const SizedBox(height: AppDimensions.spaceMd),
                    CustomTextField(
                      label: 'Express processing days',
                      controller: _expressDays,
                      keyboardType: TextInputType.number,
                      validator: _fee,
                      enabled: !_saving,
                    ),
                  ],
                ),
                SectionCard(
                  title: 'Visibility',
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _active,
                      activeThumbColor: AppColors.success,
                      title: Text(
                        'Visible to customers',
                        style: theme.textTheme.bodyLarge,
                      ),
                      onChanged: (v) => setState(() => _active = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _illustrative,
                      activeThumbColor: AppColors.warning,
                      title: Text(
                        'Sample data (not verified official info)',
                        style: theme.textTheme.bodyLarge,
                      ),
                      subtitle: Text(
                        'Turn OFF only after you checked fees and documents '
                        'with the official source.',
                        style: theme.textTheme.bodyMedium,
                      ),
                      onChanged: (v) => setState(() => _illustrative = v),
                    ),
                  ],
                ),
                CustomButton(
                  label: 'Save service',
                  icon: Icons.save_outlined,
                  isLoading: _saving,
                  onPressed: _save,
                ),
                const SizedBox(height: AppDimensions.spaceLg),
              ],
            ),
          );
        },
      ),
    );
  }
}
