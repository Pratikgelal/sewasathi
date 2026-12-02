import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../auto_assignment/providers/assignment_providers.dart';
import '../../profile/screens/profile_screen.dart';
import '../../staff_queue/screens/staff_queue_screen.dart';
import '../providers/staff_tab_provider.dart';
import 'staff_home_tab.dart';

class StaffShell extends ConsumerWidget {
  const StaffShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Makes sure this staff member exists in the workload system, so the
    // auto-assignment can find them.
    ref.watch(staffWorkloadEnsureProvider);
    final index = ref.watch(staffTabProvider);

    return Scaffold(
      body: IndexedStack(
        index: index,
        children: const [StaffHomeTab(), StaffQueueScreen(), ProfileScreen()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        indicatorColor: AppColors.secondary.withValues(alpha: 0.25),
        onDestinationSelected: ref.read(staffTabProvider.notifier).set,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.inbox_outlined),
            selectedIcon: Icon(Icons.inbox),
            label: 'Queue',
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
