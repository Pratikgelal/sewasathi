import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_l10n.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../shared/widgets/section_card.dart';
import '../../access_control/providers/access_providers.dart';
import '../providers/settings_providers.dart';

/// English / Nepali switch (US-33).
class LanguageToggle extends ConsumerWidget {
  const LanguageToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(settingsProvider).language;

    return SegmentedButton<String>(
      segments: const [
        ButtonSegment(value: 'en', label: Text('English')),
        ButtonSegment(value: 'ne', label: Text('नेपाली')),
      ],
      selected: {language},
      onSelectionChanged: (s) =>
          ref.read(settingsProvider.notifier).setLanguage(s.first),
    );
  }
}

/// Settings block for the Profile screen: language for everyone, dark mode
/// for staff (their verification dashboard).
class SettingsCard extends ConsumerWidget {
  const SettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(userProfileProvider).value?.role;
    final settings = ref.watch(settingsProvider);

    return SectionCard(
      title: context.tr('Settings'),
      children: [
        Text(
          context.tr('Language'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppDimensions.spaceSm),
        const LanguageToggle(),
        if (role == 'staff') ...[
          const SizedBox(height: AppDimensions.spaceMd),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: settings.darkMode,
            title: Text(
              context.tr('Dark mode'),
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            subtitle: Text(
              context.tr('Easier on the eyes during long reviews.'),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            onChanged: (v) =>
                ref.read(settingsProvider.notifier).setDarkMode(v),
          ),
        ],
      ],
    );
  }
}
