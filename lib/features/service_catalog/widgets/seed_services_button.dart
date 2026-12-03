import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/custom_button.dart';
import '../providers/service_providers.dart';

/// TEMPORARY, debug builds only. Loads the sample services into Firestore.
/// US-27 (Catalog Admin) later replaces this with real add/edit screens.
class SeedServicesButton extends ConsumerStatefulWidget {
  const SeedServicesButton({super.key});

  @override
  ConsumerState<SeedServicesButton> createState() => _SeedServicesButtonState();
}

class _SeedServicesButtonState extends ConsumerState<SeedServicesButton> {
  bool _loading = false;

  Future<void> _seed() async {
    setState(() => _loading = true);
    String message;
    Color color;
    try {
      await ref.read(serviceRepositoryProvider).seedSampleServices();
      message = 'Sample services saved.';
      color = AppColors.success;
    } catch (_) {
      message =
          'Could not save. Check you are admin and the rules are published.';
      color = AppColors.error;
    }
    if (!mounted) return;
    setState(() => _loading = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();
    return CustomButton(
      label: 'DEV: Load sample services',
      icon: Icons.cloud_upload_outlined,
      isOutlined: true,
      isLoading: _loading,
      onPressed: _seed,
    );
  }
}
