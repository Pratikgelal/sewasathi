import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/providers/auth_providers.dart';
import '../models/user_settings.dart';
import '../services/settings_service.dart';

final settingsServiceProvider = Provider<SettingsService>(
  (ref) => SettingsService(ref.watch(firestoreProvider)),
);

/// The saved settings of the signed-in user (null uid = defaults).
final settingsStreamProvider = StreamProvider<UserSettings>((ref) {
  final uid = ref.watch(authStateProvider).value?.uid;
  if (uid == null) return Stream.value(const UserSettings());
  return ref.watch(settingsServiceProvider).watch(uid);
});

/// The settings the app uses RIGHT NOW. A change applies at once, and is
/// saved in the background so it is remembered next time.
class SettingsController extends Notifier<UserSettings> {
  @override
  UserSettings build() {
    ref.listen<AsyncValue<UserSettings>>(settingsStreamProvider, (prev, next) {
      final saved = next.value;
      if (saved != null) state = saved;
    });
    return ref.read(settingsStreamProvider).value ?? const UserSettings();
  }

  Future<void> _apply(UserSettings next) async {
    state = next;
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return; // not signed in: keep it for this session only
    try {
      await ref.read(settingsServiceProvider).save(uid, next);
    } catch (_) {}
  }

  Future<void> setDarkMode(bool value) =>
      _apply(state.copyWith(darkMode: value));

  Future<void> setLanguage(String code) =>
      _apply(state.copyWith(language: code));
}

final settingsProvider = NotifierProvider<SettingsController, UserSettings>(
  SettingsController.new,
);
