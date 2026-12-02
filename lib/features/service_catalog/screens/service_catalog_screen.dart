import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../shared/widgets/notice_card.dart';
import '../models/service_category.dart';
import '../models/service_item.dart';
import '../providers/service_providers.dart';
import '../widgets/service_tile.dart';

/// US-04 + US-31: services grouped by category, with search and filters.
class ServiceCatalogScreen extends ConsumerStatefulWidget {
  const ServiceCatalogScreen({super.key});

  @override
  ConsumerState<ServiceCatalogScreen> createState() =>
      _ServiceCatalogScreenState();
}

class _ServiceCatalogScreenState extends ConsumerState<ServiceCatalogScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearAll() {
    _searchController.clear();
    ref.read(serviceSearchQueryProvider.notifier).set('');
    ref.read(serviceCategoryFilterProvider.notifier).set(null);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = ref.watch(filteredServicesProvider);
    final selected = ref.watch(serviceCategoryFilterProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Services')),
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
              controller: _searchController,
              onChanged: ref.read(serviceSearchQueryProvider.notifier).set,
              textInputAction: TextInputAction.search,
              style: Theme.of(context).textTheme.bodyLarge,
              decoration: InputDecoration(
                hintText: 'Search services, e.g. passport',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(serviceSearchQueryProvider.notifier).set('');
                        },
                      ),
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
                _chip('All', selected == null, () {
                  ref.read(serviceCategoryFilterProvider.notifier).set(null);
                }),
                for (final category in ServiceCategory.values)
                  _chip(category.group, selected == category, () {
                    ref
                        .read(serviceCategoryFilterProvider.notifier)
                        .set(category);
                  }),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.spaceSm),
          Expanded(
            child: filtered.when(
              loading: () =>
                  const LoadingWidget(message: 'Loading services...'),
              error: (e, s) => AppErrorWidget(
                message: 'We could not load the services.',
                onRetry: () => ref.invalidate(servicesProvider),
              ),
              data: _buildList,
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: AppDimensions.spaceSm),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => onTap(),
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

  Widget _buildList(List<ServiceItem> list) {
    if (list.isEmpty) {
      final noServicesAtAll =
          (ref.watch(servicesProvider).value ?? const []).isEmpty;
      return noServicesAtAll
          ? const EmptyStateWidget(
              icon: Icons.inventory_2_outlined,
              title: 'No services yet',
              message:
                  'Services will appear here soon. Please check back later.',
            )
          : EmptyStateWidget(
              icon: Icons.search_off,
              title: 'No matching services',
              message: 'Try a different word or choose another category.',
              actionLabel: 'Clear search and filters',
              onAction: _clearAll,
            );
    }

    final children = <Widget>[];
    for (final category in ServiceCategory.values) {
      final items = list.where((s) => s.category == category).toList();
      if (items.isEmpty) continue;

      children.add(_CategoryHeader(category: category));
      for (final service in items) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: AppDimensions.spaceMd),
            child: ServiceTile(
              service: service,
              onTap: () =>
                  context.push(AppRoutes.serviceDetail(service.serviceId)),
            ),
          ),
        );
      }
    }
    children.add(const NoticeCard(message: AppStrings.illustrativeDataNotice));

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.pagePadding,
        AppDimensions.spaceSm,
        AppDimensions.pagePadding,
        AppDimensions.spaceXl,
      ),
      children: children,
    );
  }
}

class _CategoryHeader extends StatelessWidget {
  const _CategoryHeader({required this.category});

  final ServiceCategory category;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(
        top: AppDimensions.spaceSm,
        bottom: AppDimensions.spaceSm,
      ),
      child: Row(
        children: [
          Icon(category.icon, color: AppColors.primary),
          const SizedBox(width: AppDimensions.spaceSm),
          Expanded(
            child: Text(category.title, style: theme.textTheme.titleLarge),
          ),
        ],
      ),
    );
  }
}
