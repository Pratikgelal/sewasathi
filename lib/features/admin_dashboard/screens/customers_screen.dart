import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../kyc/models/kyc_submission.dart';
import '../../kyc/providers/kyc_providers.dart';
import '../../kyc/widgets/kyc_status_chip.dart';
import '../providers/admin_providers.dart';

/// Admin: all customers with their KYC status. Tap one to review the KYC.
class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  String _query = '';
  KycStatus? _filter;

  Widget _chip(String label, KycStatus? value) {
    final selected = _filter == value;
    return Padding(
      padding: const EdgeInsets.only(right: AppDimensions.spaceSm),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => setState(() => _filter = value),
        labelStyle: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: selected ? Colors.white : AppColors.textPrimary,
        ),
        selectedColor: AppColors.primary,
        backgroundColor: AppColors.surface,
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spaceSm,
          vertical: AppDimensions.spaceMd,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final customersAsync = ref.watch(customersProvider);
    final kycByUid = {
      for (final k
          in ref.watch(allKycProvider).value ?? const <KycSubmission>[])
        k.uid: k,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Customers')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.pagePadding,
              AppDimensions.spaceMd,
              AppDimensions.pagePadding,
              AppDimensions.spaceSm,
            ),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              style: theme.textTheme.bodyLarge,
              decoration: const InputDecoration(
                hintText: 'Search by name, email or phone',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.pagePadding,
            ),
            child: Row(
              children: [
                _chip('All', null),
                _chip('KYC to review', KycStatus.pending),
                _chip('Verified', KycStatus.verified),
                _chip('Rejected', KycStatus.rejected),
                _chip('Not submitted', KycStatus.notSubmitted),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.spaceSm),
          Expanded(
            child: customersAsync.when(
              loading: () => const LoadingWidget(),
              error: (e, s) => AppErrorWidget(
                message: 'We could not load the customers.',
                onRetry: () => ref.invalidate(customersProvider),
              ),
              data: (customers) {
                final list = customers.where((c) {
                  final status =
                      kycByUid[c.uid]?.status ?? KycStatus.notSubmitted;
                  if (_filter != null && status != _filter) return false;
                  if (_query.isEmpty) return true;
                  return '${c.fullName} ${c.email} ${c.phoneNumber}'
                      .toLowerCase()
                      .contains(_query);
                }).toList();

                if (list.isEmpty) {
                  return const EmptyStateWidget(
                    icon: Icons.people_outline,
                    title: 'No customers found',
                    message: 'Registered customers will appear here.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(AppDimensions.pagePadding),
                  itemCount: list.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: AppDimensions.spaceMd),
                  itemBuilder: (context, index) {
                    final c = list[index];
                    final status =
                        kycByUid[c.uid]?.status ?? KycStatus.notSubmitted;
                    return Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () =>
                            context.push(AppRoutes.adminCustomer(c.uid)),
                        child: Padding(
                          padding: const EdgeInsets.all(AppDimensions.spaceMd),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: AppColors.primary,
                                child: Text(
                                  c.fullName.isEmpty
                                      ? '?'
                                      : c.fullName[0].toUpperCase(),
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                              const SizedBox(width: AppDimensions.spaceMd),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      c.fullName,
                                      style: theme.textTheme.titleMedium,
                                    ),
                                    Text(
                                      c.email,
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                    const SizedBox(height: 6),
                                    KycStatusChip(status: status),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
