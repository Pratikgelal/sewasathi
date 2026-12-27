import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// US-33: English / Nepali.
///
/// HOW IT WORKS: the English sentence itself is the key.
///   Text(context.tr('Log in'))
/// In Nepali mode the sentence is looked up in [_ne]. A sentence that is not
/// in the list simply stays in English, so nothing ever breaks.
///
/// TO TRANSLATE MORE: add a line  'English text': 'नेपाली पाठ',  to [_ne]
/// and wrap the text with context.tr(...).
class AppL10n {
  AppL10n(this.locale);

  final Locale locale;

  static const List<Locale> supportedLocales = [Locale('en'), Locale('ne')];

  static const LocalizationsDelegate<AppL10n> delegate = _AppL10nDelegate();

  static AppL10n of(BuildContext context) =>
      Localizations.of<AppL10n>(context, AppL10n) ??
      AppL10n(const Locale('en'));

  String t(String english) =>
      locale.languageCode == 'ne' ? (_ne[english] ?? english) : english;

  static const Map<String, String> _ne = {
    // navigation
    'Home': 'गृहपृष्ठ',
    'Services': 'सेवाहरू',
    'Applications': 'निवेदनहरू',
    'Profile': 'प्रोफाइल',
    'Dashboard': 'ड्यासबोर्ड',
    'Queue': 'कार्यसूची',
    'Staff': 'कर्मचारी',
    'Customers': 'ग्राहकहरू',
    // login / register
    'Log in': 'लग इन',
    'Log out': 'लग आउट',
    'Register': 'दर्ता गर्नुहोस्',
    'Create account': 'खाता बनाउनुहोस्',
    'Email address': 'इमेल ठेगाना',
    'Password': 'पासवर्ड',
    'Confirm password': 'पासवर्ड पुष्टि गर्नुहोस्',
    'Full name': 'पूरा नाम',
    'Phone number': 'फोन नम्बर',
    'Forgot password?': 'पासवर्ड बिर्सनुभयो?',
    "Don't have an account?": 'खाता छैन?',
    'Already have an account?': 'पहिले नै खाता छ?',
    'Welcome back': 'फेरि स्वागत छ',
    'Log in to continue.': 'जारी राख्न लग इन गर्नुहोस्।',
    'Create your account': 'आफ्नो खाता बनाउनुहोस्',
    'Fill in your details to get started.': 'सुरु गर्न आफ्नो विवरण भर्नुहोस्।',
    // customer home
    'Namaste': 'नमस्ते',
    'Which government service do you need today?':
        'आज तपाईंलाई कुन सरकारी सेवा चाहिन्छ?',
    'Browse by category': 'वर्ग अनुसार हेर्नुहोस्',
    'See all services': 'सबै सेवाहरू हेर्नुहोस्',
    'Book a callback': 'कलब्याक बुक गर्नुहोस्',
    // services
    'Search services, e.g. passport': 'सेवा खोज्नुहोस्, जस्तै राहदानी',
    'All': 'सबै',
    'No services yet': 'अहिलेसम्म कुनै सेवा छैन',
    'No matching services': 'मिल्ने सेवा भेटिएन',
    'Apply Now': 'अहिले आवेदन दिनुहोस्',
    'Documents you need': 'आवश्यक कागजातहरू',
    'Fee breakdown': 'शुल्क विवरण',
    'Read aloud': 'ठूलो स्वरमा सुन्नुहोस्',
    'Stop reading': 'पढ्न रोक्नुहोस्',
    // applications
    'My applications': 'मेरा निवेदनहरू',
    'Active': 'सक्रिय',
    'Archive': 'अभिलेख',
    'No active applications': 'कुनै सक्रिय निवेदन छैन',
    'Your archive is empty': 'तपाईंको अभिलेख खाली छ',
    'Browse services': 'सेवाहरू हेर्नुहोस्',
    'Receipt': 'रसिद',
    'Finished document': 'तयार कागजात',
    // profile / settings
    'My profile': 'मेरो प्रोफाइल',
    'Email': 'इमेल',
    'Phone': 'फोन',
    'Email status': 'इमेलको अवस्था',
    'Account type': 'खाताको प्रकार',
    'Verified': 'प्रमाणित',
    'Not verified yet': 'अहिलेसम्म प्रमाणित भएको छैन',
    'KYC verification': 'KYC प्रमाणीकरण',
    'Start KYC verification': 'KYC प्रमाणीकरण सुरु गर्नुहोस्',
    'View my KYC': 'मेरो KYC हेर्नुहोस्',
    'Fix and resubmit KYC': 'सुधार गरी पुनः पेश गर्नुहोस्',
    'Settings': 'सेटिङ',
    'Language': 'भाषा',
    'Dark mode': 'अँध्यारो मोड',
    'Easier on the eyes during long reviews.':
        'लामो समीक्षाका बेला आँखालाई सजिलो।',
    'My document vault': 'मेरो कागजात भण्डार',
    'Notifications': 'सूचनाहरू',
  };
}

class _AppL10nDelegate extends LocalizationsDelegate<AppL10n> {
  const _AppL10nDelegate();

  @override
  bool isSupported(Locale locale) => AppL10n.supportedLocales.any(
    (l) => l.languageCode == locale.languageCode,
  );

  @override
  Future<AppL10n> load(Locale locale) =>
      SynchronousFuture<AppL10n>(AppL10n(locale));

  @override
  bool shouldReload(_AppL10nDelegate old) => false;
}

extension TranslateContext on BuildContext {
  /// Translates an English sentence (see [AppL10n]).
  String tr(String english) => AppL10n.of(this).t(english);
}
