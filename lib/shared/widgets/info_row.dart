import 'package:flutter/material.dart';

import '../../core/theme/app_dimensions.dart';

/// A small grey label with its value underneath. Empty values show "-".
class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 2),
          Text(
            value.trim().isEmpty ? '-' : value,
            style: theme.textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}
