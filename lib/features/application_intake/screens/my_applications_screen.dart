import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../customer_dashboard/providers/customer_tab_provider.dart';
import '../../document_preview/screens/document_preview_screen.dart';
import '../models/application_item.dart';
import '../models/application_status.dart';
import '../providers/application_providers.dart';
import '../widgets/application_tile.dart';

/// The customer's "Applications" tab.
/// Active: work in progress. Archive (US-42): finished or rejected
/// applications, with their receipts and finished documents.
class MyApplicationsScreen extends ConsumerWidget {
  const MyApplicationsScreen({super.key});

  bool _isArchived(ApplicationItem a) =>
      a.status == ApplicationStatus.completed ||
      a.status == ApplicationStatus.rejected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appsAsync = ref.watch(myApplicationsProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My applications'),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: AppColors.secondary,
            labelStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            tabs: [
              Tab(text: 'Active'),
              Tab(text: 'Archive'),
            ],
          ),
        ),
        body: appsAsync.when(
          loading: () => const LoadingWidget(),
          error: (e, s) => AppErrorWidget(
            message: 'We could not load your applications.',
            onRetry: () => ref.invalidate(myApplicationsProvider),
          ),
          data: (apps) {
            final active = apps.where((a) => !_isArchived(a)).toList();
            final archive = apps.where(_isArchived).toList();

            return TabBarView(
              children: [
                _list(
                  context,
                  ref,
                  active,
                  emptyTitle: 'No active applications',
                  emptyMessage: apps.isEmpty
                      ? 'Choose a service to start your first application.'
                      : 'Finished applications are in the Archive tab.',
                  showBrowse: true,
                  archive: false,
                ),
                _list(
                  context,
                  ref,
                  archive,
                  emptyTitle: 'Your archive is empty',
                  emptyMessage:
                      'Completed applications, receipts and finished '
                      'documents will be kept here.',
                  showBrowse: false,
                  archive: true,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _list(
    BuildContext context,
    WidgetRef ref,
    List<ApplicationItem> list, {
    required String emptyTitle,
    required String emptyMessage,
    required bool showBrowse,
    required bool archive,
  }) {
    if (list.isEmpty) {
      return EmptyStateWidget(
        icon: archive ? Icons.inventory_2_outlined : Icons.folder_open_outlined,
        title: emptyTitle,
        message: emptyMessage,
        actionLabel: showBrowse ? 'Browse services' : null,
        onAction: showBrowse
            ? () => ref.read(customerTabProvider.notifier).set(1)
            : null,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppDimensions.pagePadding),
      itemCount: list.length,
      separatorBuilder: (context, index) =>
          const SizedBox(height: AppDimensions.spaceMd),
      itemBuilder: (context, index) {
        final app = list[index];
        final tile = ApplicationTile(
          application: app,
          showActionNeeded: true,
          onTap: () => app.status == ApplicationStatus.draft
              ? context.push(AppRoutes.applyForm(app.applicationId))
              : context.push(AppRoutes.applicationTracking(app.applicationId)),
        );
        if (!archive) return tile;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            tile,
            const SizedBox(height: AppDimensions.spaceSm),
            Wrap(
              spacing: AppDimensions.spaceSm,
              runSpacing: AppDimensions.spaceSm,
              children: [
                if (app.isPaid)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, AppDimensions.minTouchTarget),
                    ),
                    onPressed: () =>
                        context.push(AppRoutes.receipt(app.applicationId)),
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: const Text('Receipt'),
                  ),
                if (app.hasFinalDocument)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, AppDimensions.minTouchTarget),
                    ),
                    onPressed: () => openDocumentPreview(
                      context,
                      storagePath: app.finalDocumentPath ?? '',
                      fileName: app.finalDocumentName ?? 'Finished document',
                    ),
                    icon: const Icon(Icons.description_outlined),
                    label: const Text('Finished document'),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}
