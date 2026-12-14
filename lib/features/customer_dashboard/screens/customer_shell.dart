import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../application_intake/screens/my_applications_screen.dart';
import '../../kyc/models/kyc_submission.dart';
import '../../kyc/providers/kyc_providers.dart';
import '../../profile/screens/profile_screen.dart';
import '../../service_catalog/screens/service_catalog_screen.dart';
import '../providers/customer_tab_provider.dart';
import 'customer_home_tab.dart';

/// Customer area: four tabs with a bottom navigation bar.
/// Asks for KYC verification once if the customer has not done it yet.
class CustomerShell extends ConsumerStatefulWidget {
  const CustomerShell({super.key});

  @override
  ConsumerState<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends ConsumerState<CustomerShell> {
  @override
  void initState() {
    super.initState();
    ref.listenManual<AsyncValue<KycSubmission?>>(
      myKycProvider,
      (previous, next) => _maybePrompt(next),
      fireImmediately: true,
    );
  }

  void _maybePrompt(AsyncValue<KycSubmission?> kyc) {
    if (!kyc.hasValue || ref.read(kycPromptShownProvider)) return;
    final status = kyc.value?.status ?? KycStatus.notSubmitted;
    if (status != KycStatus.notSubmitted) return;

    ref.read(kycPromptShownProvider.notifier).markShown();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(
            Icons.badge_outlined,
            size: 48,
            color: AppColors.warning,
          ),
          title: const Text('Verify your identity'),
          content: Text(
            'Please complete your KYC verification once. You need it before '
            'you can apply for any service.',
            style: Theme.of(ctx).textTheme.bodyLarge,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Later'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                context.push(AppRoutes.kyc);
              },
              child: const Text('Verify now'),
            ),
          ],
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final index = ref.watch(customerTabProvider);

    return Scaffold(
      body: IndexedStack(
        index: index,
        children: const [
          CustomerHomeTab(),
          ServiceCatalogScreen(),
          MyApplicationsScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        indicatorColor: AppColors.secondary.withValues(alpha: 0.25),
        onDestinationSelected: ref.read(customerTabProvider.notifier).set,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Services',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_open_outlined),
            selectedIcon: Icon(Icons.folder_open),
            label: 'Applications',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
