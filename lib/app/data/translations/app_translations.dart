import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../language_strings.dart';
import 'en.dart';
import 'hi.dart';
import 'es.dart';
import 'fr.dart';
import 'de.dart';
import 'pt.dart';
import 'id.dart';
import 'ar.dart';
import 'ru.dart';
import 'ja.dart';
import 'ko.dart';
import 'tr.dart';
import 'vi.dart';

/// Offline GetX translations for every language offered by the picker.
class AppTranslations extends Translations {
  static final supportedLocales = LanguageOption.all.map((language) => Locale(language.code)).toList();

  /// Stored unsupported/legacy codes safely fall back to English.
  static Locale localeFor(String? code) =>
      Locale(LanguageOption.all.any((language) => language.code == code) ? code! : 'en');

  @override
  Map<String, Map<String, String>> get keys => {
    'en': enTranslations,
    'hi': hiTranslations,
    'es': esTranslations,
    'fr': frTranslations,
    'de': deTranslations,
    'pt': ptTranslations,
    'id': idTranslations,
    'ar': arTranslations,
    'ru': ruTranslations,
    'ja': jaTranslations,
    'ko': koTranslations,
    'tr': trTranslations,
    'vi': viTranslations,
  };
}
