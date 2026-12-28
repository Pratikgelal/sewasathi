import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../payment/models/payment_record.dart';
import '../../payment/providers/payment_providers.dart';

/// US-50: the admin creates and switches promo codes (e.g. student referral).
class PromoCodesScreen extends ConsumerWidget {
  const PromoCodesScreen({super.key});

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final code = TextEditingController();
    final value = TextEditingController();
    final label = TextEditingController(text: 'Student referral');
    var kind = 'percent';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('New promo code'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: code,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    hintText: 'Code, e.g. STUDENT10',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: label,
                  decoration: const InputDecoration(hintText: 'Description'),
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'percent', label: Text('Percent')),
                    ButtonSegment(value: 'fixed', label: Text('NPR off')),
                  ],
                  selected: {kind},
                  onSelectionChanged: (s) => setState(() => kind = s.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: value,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: kind == 'percent'
                        ? 'Percent (1-100)'
                        : 'Amount in NPR',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    final text = code.text.trim().toUpperCase();
    final amount = int.tryParse(value.text.trim()) ?? 0;
    final description = label.text.trim();
    code.dispose();
    value.dispose();
    label.dispose();

    if (ok != true) return;
    if (text.isEmpty || amount <= 0 || (kind == 'percent' && amount > 100)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Enter a code and a valid amount.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
      return;
    }
    try {
      await ref
          .read(paymentServiceProvider)
          .savePromo(
            PromoCode(
              code: text,
              kind: kind,
              value: amount,
              active: true,
              label: description,
            ),
          );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save the code.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final promos = ref.watch(promoCodesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Promo codes')),
      body: promos.when(
        loading: () => const LoadingWidget(),
        error: (e, s) => AppErrorWidget(
          message: 'We could not load the promo codes.',
          onRetry: () => ref.invalidate(promoCodesProvider),
        ),
        data: (list) => ListView(
          padding: const EdgeInsets.all(AppDimensions.pagePadding),
          children: [
            CustomButton(
              label: 'Add a promo code',
              icon: Icons.add,
              onPressed: () => _add(context, ref),
            ),
            const SizedBox(height: AppDimensions.spaceMd),
            if (list.isEmpty)
              const SizedBox(
                height: 260,
                child: EmptyStateWidget(
                  icon: Icons.local_offer_outlined,
                  title: 'No promo codes',
                  message: 'Add one, for example STUDENT10.',
                ),
              ),
            for (final p in list)
              Card(
                child: SwitchListTile(
                  value: p.active,
                  activeThumbColor: AppColors.success,
                  title: Text(p.code, style: theme.textTheme.titleMedium),
                  subtitle: Text(
                    '${p.kind == 'percent' ? '${p.value}% off' : 'NPR ${p.value} off'}'
                    ' the service fee${p.label.isEmpty ? '' : ' - ${p.label}'}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  onChanged: (v) => ref
                      .read(paymentServiceProvider)
                      .setPromoActive(p.code, v),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
