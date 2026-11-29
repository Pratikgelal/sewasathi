import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../service_catalog/models/service_item.dart';

/// "Additional instructions" and "Important notes" for a service.
/// Shows nothing for a list that is empty.
class InstructionsSection extends StatelessWidget {
  const InstructionsSection({super.key, required this.service});

  final ServiceItem service;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (service.instructions.isNotEmpty) ...[
          const SizedBox(height: AppDimensions.spaceMd),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.spaceMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Additional instructions',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppDimensions.spaceSm),
                  for (final line in service.instructions)
                    Padding(
                      padding: const EdgeInsets.only(
                        bottom: AppDimensions.spaceSm,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.check_circle_outline,
                              size: 22,
                              color: AppColors.secondary,
                            ),
                          ),
                          const SizedBox(width: AppDimensions.spaceSm),
                          Expanded(
                            child: Text(line, style: theme.textTheme.bodyLarge),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        for (final note in service.importantNotes) ...[
          const SizedBox(height: AppDimensions.spaceMd),
          NoticeCard(
            message: note,
            icon: Icons.warning_amber_rounded,
            color: AppColors.warning,
          ),
        ],
      ],
    );
  }
}
