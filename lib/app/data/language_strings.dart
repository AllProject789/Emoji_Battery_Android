import 'package:get/get.dart';

/// Copy for the Select language screen.
class LanguageStrings {
  LanguageStrings._();

  static String get title => ('Select language').tr;
  static String get english => 'English';
  static String get chooseRegion => 'Choose your region'.tr;
  static String get next => 'Next'.tr;
}

class EnglishRegion {
  const EnglishRegion(this.code, this.flag, this.label, this.country);
  final String code;
  final String flag;
  final String label;
  final String country;

  static const all = [
    EnglishRegion('GB', '🇬🇧', 'English (UK)', 'United Kingdom'),
    EnglishRegion('US', '🇺🇸', 'English (US)', 'United States'),
    EnglishRegion('AU', '🇦🇺', 'English (Australia)', 'Australia'),
    EnglishRegion('NZ', '🇳🇿', 'English (New Zealand)', 'New Zealand'),
    EnglishRegion('IN', '🇮🇳', 'English (India)', 'India'),
    EnglishRegion('SG', '🇸🇬', 'English (Singapore)', 'Singapore'),
    EnglishRegion('ZA', '🇿🇦', 'English (South Africa)', 'South Africa'),
  ];
}

/// One selectable language row.
class LanguageOption {
  const LanguageOption({required this.code, required this.flag, required this.name, required this.nativeName});

  final String code;
  final String flag;
  final String name;
  final String nativeName;

  /// "English (English)" style label.
  String get label => '$name ($nativeName)';

  static const all = [
    LanguageOption(code: 'en', flag: '🇬🇧', name: 'English', nativeName: 'English'),
    LanguageOption(code: 'hi', flag: '🇮🇳', name: 'Hindi', nativeName: 'हिन्दी'),
    LanguageOption(code: 'es', flag: '🇪🇸', name: 'Spanish', nativeName: 'Español'),
    LanguageOption(code: 'fr', flag: '🇫🇷', name: 'French', nativeName: 'Français'),
    LanguageOption(code: 'de', flag: '🇩🇪', name: 'German', nativeName: 'Deutsch'),
    LanguageOption(code: 'pt', flag: '🇵🇹', name: 'Portuguese', nativeName: 'Português'),
    LanguageOption(code: 'id', flag: '🇮🇩', name: 'Indonesian', nativeName: 'Bahasa Indonesia'),
    LanguageOption(code: 'ar', flag: '🇸🇦', name: 'Arabic', nativeName: 'العربية'),
    LanguageOption(code: 'ru', flag: '🇷🇺', name: 'Russian', nativeName: 'Русский'),
    LanguageOption(code: 'ja', flag: '🇯🇵', name: 'Japanese', nativeName: '日本語'),
    LanguageOption(code: 'ko', flag: '🇰🇷', name: 'Korean', nativeName: '한국어'),
    LanguageOption(code: 'tr', flag: '🇹🇷', name: 'Turkish', nativeName: 'Türkçe'),
    LanguageOption(code: 'vi', flag: '🇻🇳', name: 'Vietnamese', nativeName: 'Tiếng Việt'),
  ];
}
