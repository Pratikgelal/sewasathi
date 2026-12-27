import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_strings.dart';
import 'core/l10n/app_l10n.dart';
import 'core/routes/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/access_control/providers/access_providers.dart';
import 'features/settings/providers/settings_providers.dart';

/// Root widget: wires together the theme, the language and the router.
class SewaSathiApp extends ConsumerWidget {
  const SewaSathiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final settings = ref.watch(settingsProvider);
    final isStaff = ref.watch(userProfileProvider).value?.role == 'staff';

    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      // US-48: dark mode applies to the staff verification area.
      themeMode: (isStaff && settings.darkMode)
          ? ThemeMode.dark
          : ThemeMode.light,
      // US-33: the whole interface follows the chosen language.
      locale: Locale(settings.language),
      supportedLocales: AppL10n.supportedLocales,
      localizationsDelegates: const [
        AppL10n.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
    );
  }
}
