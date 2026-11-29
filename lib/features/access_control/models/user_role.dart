/// The three roles in SewaSathi. The Firestore value is the enum name.
enum UserRole {
  customer,
  staff,
  admin;

  /// Returns null for unknown text, so a bad value never grants access.
  static UserRole? fromString(String? value) {
    for (final role in UserRole.values) {
      if (role.name == value) return role;
    }
    return null;
  }

  /// Each role owns one area of the app: /customer, /staff or /admin.
  String get homePath => '/$name';

  bool canOpen(String location) =>
      location == homePath || location.startsWith('$homePath/');
}
