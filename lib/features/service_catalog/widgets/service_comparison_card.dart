import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/utils/helpers.dart';
import '../models/service_item.dart';

/// US-46: Standard and Express fees and processing times side by side.
class ServiceComparisonCard extends StatelessWidget {
  const ServiceComparisonCard({super.key, required this.service});

  final ServiceItem service;

  @override
  Widget build(BuildContext context) {
    if (!service.hasExpress) return const SizedBox.shrink();
    final theme = Theme.of(context);

    Widget cell(String text, {bool bold = false, Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyLarge?.copyWith(
          fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
          color: color,
        ),
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Standard or Express?', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppDimensions.spaceMd),
            Table(
              border: TableBorder.all(color: AppColors.divider),
              children: [
                TableRow(
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                  ),
                  children: [
                    cell(''),
                    cell('Standard', bold: true),
                    cell('Express', bold: true, color: AppColors.secondary),
                  ],
                ),
                TableRow(
                  children: [
                    cell('Total fee', bold: true),
                    cell(Helpers.formatNpr(service.totalFee)),
                    cell(
                      Helpers.formatNpr(
                        service.totalFee + service.expressSurcharge,
                      ),
                    ),
                  ],
                ),
                TableRow(
                  children: [
                    cell('Express extra', bold: true),
                    cell('-'),
                    cell('+ ${Helpers.formatNpr(service.expressSurcharge)}'),
                  ],
                ),
                TableRow(
                  children: [
                    cell('Processing time', bold: true),
                    cell(
                      service.standardDays > 0
                          ? '${service.standardDays} days'
                          : '-',
                    ),
                    cell('${service.expressDays} days'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceSm),
            Text(
              'Times and fees are illustrative estimates, not official figures.',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
