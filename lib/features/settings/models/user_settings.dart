/// A person's preferences, stored at user_settings/{uid}.
class UserSettings {
  const UserSettings({this.darkMode = false, this.language = 'en'});

  /// Dark theme (US-48). Applied to the staff area.
  final bool darkMode;

  /// 'en' or 'ne' (US-33).
  final String language;

  UserSettings copyWith({bool? darkMode, String? language}) => UserSettings(
    darkMode: darkMode ?? this.darkMode,
    language: language ?? this.language,
  );

  static UserSettings fromMap(Map<String, dynamic> m) => UserSettings(
    darkMode: m['darkMode'] as bool? ?? false,
    language: (m['language'] as String?) == 'ne' ? 'ne' : 'en',
  );

  Map<String, dynamic> toMap() => {'darkMode': darkMode, 'language': language};
}
