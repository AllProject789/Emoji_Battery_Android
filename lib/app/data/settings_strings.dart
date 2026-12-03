import 'package:get/get.dart';

/// Copy for the Setting tab and the Not-Allowed Apps screen.
class SettingsStrings {
  SettingsStrings._();

  static String get emojiBattery => ('Emoji battery').tr;

  // Setting tab
  static String get getPremium => ('Get Premium').tr;
  static String get premiumSubtitle => ('Remove ads, unlimited features').tr;
  static String get languageSetting => ('Language Setting').tr;
  static String get notAllowedApp => ('Not-Allowed App').tr;
  static String get privacyPolicy => ('Privacy Policy').tr;
  static String get termsOfUse => ('Terms of Use').tr;
  static String get adPrivacyOptions => ('Ad Privacy Options').tr;
  static String get shareApp => ('Share app').tr;
  static String get rateUs => ('Rate us').tr;
  static String get version => ('Version').tr;

  /// Language code → display name (fallback: English).
  static const languageNames = <String, String>{
    'en': 'English',
    'hi': 'हिन्दी',
    'es': 'Español',
    'fr': 'Français',
    'de': 'Deutsch',
    'pt': 'Português',
    'it': 'Italiano',
    'ru': 'Русский',
    'ar': 'العربية',
    'id': 'Indonesia',
    'tr': 'Türkçe',
    'vi': 'Tiếng Việt',
    'ja': '日本語',
    'ko': '한국어',
    'zh': '中文',
    'bn': 'বাংলা',
  };
  static const defaultLanguage = 'English';

  // Not-Allowed Apps
  static String get notAllowedHeader => ('Not-Allowed Apps').tr;
  static String get notAllowedSubtitle => ('The emoji battery hides in these apps to avoid overlapping.').tr;
  static String get save => ('Save').tr;
  static String get saved => ('Saved').tr;

  // After-Apply sheet (reference: "Apps that hide Battery-Icon")
  static String get hideAppsTitle => ('Apps that hide Battery-Icon').tr;
  static String get hideAppsSubtitle => ('Selected apps will show the system status bar to avoid overlapping').tr;
  static String get set => ('Set').tr;
}
