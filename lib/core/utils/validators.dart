/// Form validators. Each returns an error message, or null when valid.
class Validators {
  Validators._();

  static String? fullName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter your full name.';
    if (v.length < 3) return 'Name must be at least 3 characters.';
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter your email address.';
    final regex = RegExp(r'^[\w.+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$');
    if (!regex.hasMatch(v)) return 'Please enter a valid email address.';
    return null;
  }

  /// Nepali mobile numbers: 10 digits starting with 97 or 98,
  /// optionally written with +977.
  static String? phone(String? value) {
    final v = (value ?? '').replaceAll(RegExp(r'[\s-]'), '');
    if (v.isEmpty) return 'Please enter your phone number.';
    if (!RegExp(r'^(\+977)?9[78]\d{8}$').hasMatch(v)) {
      return 'Enter a valid Nepali mobile number, e.g. 98XXXXXXXX.';
    }
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Please enter a password.';
    if (v.length < 8) return 'Password must be at least 8 characters.';
    if (!RegExp(r'[A-Z]').hasMatch(v)) {
      return 'Include at least one capital letter.';
    }
    if (!RegExp(r'[a-z]').hasMatch(v)) {
      return 'Include at least one small letter.';
    }
    if (!RegExp(r'\d').hasMatch(v)) return 'Include at least one number.';
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if ((value ?? '').isEmpty) return 'Please confirm your password.';
    if (value != original) return 'Passwords do not match.';
    return null;
  }
}
