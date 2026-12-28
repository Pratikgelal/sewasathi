
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/utils/csv_builder.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_dropdown.dart';
import '../../../shared/widgets/info_row.dart';
import '../../../shared/widgets/section_card.dart';
import '../../admin_dashboard/providers/admin_providers.dart';
import '../../admin_dashboard/widgets/stat_card.dart';
import '../../application_intake/models/application_status.dart';
import '../../feedback/providers/feedback_providers.dart';
import '../../payment/providers/payment_providers.dart';

/// US-38: analytics dashboard. US-49: monthly CSV reports.
class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  late String _month = DateFormat('yyyy-MM').format(DateTime.now());

  List<String> get _months {
    final now = DateTime.now();
    return [
      for (var i = 0; i < 12; i++)
        DateFormat('yyyy-MM').format(DateTime(now.year, now.month - i, 1)),
    ];
  }

  String _monthOf(DateTime? d) =>
      d == null ? '' : DateFormat('yyyy-MM').format(d);

  Future<void> _copy(String csv, String what) async {
    await Clipboard.setData(ClipboardData(text: csv));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$what copied. Paste it into Excel or Google Sheets.'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final apps = ref.watch(allApplicationsProvider).value ?? const [];
    final payments = ref.watch(allPaymentsProvider).value ?? const [];
    final feedback = ref.watch(allFeedbackProvider).value ?? const [];

    final submitted = apps
        .where((a) => a.status != ApplicationStatus.draft)
        .toList();
    final pendingVerification = apps
        .where(
          (a) =>
              a.status == ApplicationStatus.assigned ||
              a.status == ApplicationStatus.underReview,
        )
        .length;
    final completed = apps
        .where((a) => a.status == ApplicationStatus.completed)
        .length;
    final revenue = payments.fold<int>(0, (sum, p) => sum + p.amount);
    final govCollected = payments.fold<int>(
      0,
      (sum, p) => sum + p.governmentFee,
    );
    final serviceCollected = payments.fold<int>(
      0,
      (sum, p) => sum + p.serviceFee - p.discount,
    );
    final average = feedback.isEmpty
        ? null
        : feedback.fold<int>(0, (sum, f) => sum + f.rating) / feedback.length;

    final byStatus = <ApplicationStatus, int>{};
    for (final a in submitted) {
      byStatus[a.status] = (byStatus[a.status] ?? 0) + 1;
    }
    final ratingsByStaff = <String, List<int>>{};
    for (final f in feedback) {
      ratingsByStaff.putIfAbsent(f.staffName, () => []).add(f.rating);
    }

    String appsCsv() {
      final rows = <List<String>>[
        [
          'Application ID',
          'Service',
          'Customer',
          'Status',
          'Priority',
          'Assigned staff',
          'Submitted',
          'Total fee (NPR)',
          'Payment',
        ],
        for (final a in submitted.where(
          (a) => _monthOf(a.submittedAt) == _month,
        ))
          [
            a.applicationId,
            a.serviceName,
            a.customerName,
            a.status.label,
            a.priority.label,
            a.assignedStaffName ?? '',
            Helpers.formatDateTime(a.submittedAt),
            '${a.totalFee}',
            a.isPaid ? 'Paid' : 'Unpaid',
          ],
      ];
      return CsvBuilder.encode(rows);
    }

    String financeCsv() {
      final monthly = payments
          .where((p) => _monthOf(p.paidAt) == _month)
          .toList();
      final rows = <List<String>>[
        [
          'Application ID',
          'Service',
          'Customer',
          'Method',
          'Reference',
          'Government fee',
          'Service fee',
          'Discount',
          'Total paid',
          'Paid on',
        ],
        for (final p in monthly)
          [
            p.applicationId,
            p.serviceName,
            p.customerName,
            p.methodLabel,
            p.reference,
            '${p.governmentFee}',
            '${p.serviceFee}',
            '${p.discount}',
            '${p.amount}',
            Helpers.formatDateTime(p.paidAt),
          ],
        [
          'TOTAL',
          '',
          '',
          '',
          '',
          '${monthly.fold<int>(0, (s, p) => s + p.governmentFee)}',
          '${monthly.fold<int>(0, (s, p) => s + p.serviceFee)}',
          '${monthly.fold<int>(0, (s, p) => s + p.discount)}',
          '${monthly.fold<int>(0, (s, p) => s + p.amount)}',
          '',
        ],
      ];
      return CsvBuilder.encode(rows);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Analytics and reports')),
      body: ListView(
        padding: const EdgeInsets.all(AppDimensions.pagePadding),
        children: [
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: AppDimensions.spaceMd,
              crossAxisSpacing: AppDimensions.spaceMd,
              mainAxisExtent: 130,
            ),
            children: [
              StatCard(
                label: 'Total applications',
                value: '${submitted.length}',
                icon: Icons.folder_copy_outlined,
                color: AppColors.primary,
              ),
              StatCard(
                label: 'Pending verifications',
                value: '$pendingVerification',
                icon: Icons.fact_check_outlined,
                color: AppColors.warning,
              ),
              StatCard(
                label: 'Revenue collected',
                value: Helpers.formatNpr(revenue),
                icon: Icons.payments_outlined,
                color: AppColors.success,
              ),
              StatCard(
                label: 'Completed',
                value: '$completed',
                icon: Icons.task_alt,
                color: AppColors.secondary,
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spaceMd),
          SectionCard(
            title: 'Revenue breakdown',
            children: [
              InfoRow(
                label: 'Government fees collected',
                value: Helpers.formatNpr(govCollected),
              ),
              InfoRow(
                label: 'SewaSathi service fees collected',
                value: Helpers.formatNpr(serviceCollected),
              ),
              InfoRow(label: 'Paid applications', value: '${payments.length}'),
              Text(
                'Payments are in TEST MODE until a real gateway is connected.',
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
          SectionCard(
            title: 'Applications by status',
            children: [
              if (byStatus.isEmpty)
                Text('No applications yet.', style: theme.textTheme.bodyLarge),
              for (final e in byStatus.entries)
                InfoRow(label: e.key.label, value: '${e.value}'),
            ],
          ),
          SectionCard(
            title: 'Staff ratings',
            children: [
              InfoRow(
                label: 'Average rating',
                value: average == null
                    ? 'No feedback yet'
                    : '${average.toStringAsFixed(1)} / 5',
              ),
              for (final e in ratingsByStaff.entries)
                InfoRow(
                  label: e.key,
                  value:
                      '${(e.value.reduce((a, b) => a + b) / e.value.length).toStringAsFixed(1)} / 5 (${e.value.length} rating(s))',
                ),
            ],
          ),
          SectionCard(
            title: 'Monthly reports (CSV)',
            children: [
              CustomDropdown(
                label: 'Month',
                items: _months,
                value: _month,
                onChanged: (v) => setState(() => _month = v ?? _month),
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              CustomButton(
                label: 'Copy applications report',
                icon: Icons.copy_all_outlined,
                onPressed: () => _copy(appsCsv(), 'Applications report'),
              ),
              const SizedBox(height: AppDimensions.spaceSm),
              CustomButton(
                label: 'Copy financial report',
                icon: Icons.copy_all_outlined,
                isOutlined: true,
                onPressed: () => _copy(financeCsv(), 'Financial report'),
              ),
              const SizedBox(height: AppDimensions.spaceSm),
              Text(
                'The report is copied as CSV text. Paste it into Excel or '
                'Google Sheets. (Saving a .csv file directly needs an extra '
                'package and is not included yet.)',
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
