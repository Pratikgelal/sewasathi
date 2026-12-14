import 'package:flutter/material.dart';

import '../theme/app_dimensions.dart';

/// Drop-down with the label ABOVE the box, matching [CustomTextField].
class CustomDropdown extends StatelessWidget {
  const CustomDropdown({
    super.key,
    required this.label,
    required this.items,
    required this.value,
    required this.onChanged,
    this.validator,
    this.hint,
    this.enabled = true,
  });

  final String label;
  final List<String> items;
  final String? value;
  final ValueChanged<String?> onChanged;
  final String? Function(String?)? validator;
  final String? hint;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.titleMedium),
        const SizedBox(height: AppDimensions.spaceSm),
        DropdownButtonFormField<String>(
          initialValue: items.contains(value) ? value : null,
          isExpanded: true,
          style: theme.textTheme.bodyLarge,
          items: [
            for (final item in items)
              DropdownMenuItem<String>(value: item, child: Text(item)),
          ],
          onChanged: enabled ? onChanged : null,
          validator: validator,
          decoration: InputDecoration(hintText: hint ?? 'Select'),
        ),
      ],
    );
  }
}
