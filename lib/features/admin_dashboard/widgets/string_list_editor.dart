
import 'package:flutter/material.dart';

import '../../../core/theme/app_dimensions.dart';

/// A list of text lines the admin can add to and remove from
/// (document checklist, instructions, notes).
class StringListEditor extends StatelessWidget {
  const StringListEditor({
    super.key,
    required this.title,
    required this.hint,
    required this.controllers,
    required this.onAdd,
    required this.onRemove,
  });

  final String title;
  final String hint;
  final List<TextEditingController> controllers;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleMedium),
        const SizedBox(height: AppDimensions.spaceSm),
        for (var i = 0; i < controllers.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppDimensions.spaceSm),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controllers[i],
                    style: theme.textTheme.bodyLarge,
                    decoration: InputDecoration(hintText: hint),
                  ),
                ),
                IconButton(
                  tooltip: 'Remove',
                  onPressed: () => onRemove(i),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
        TextButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add_circle_outline),
          label: const Text('Add another'),
        ),
      ],
    );
  }
}
