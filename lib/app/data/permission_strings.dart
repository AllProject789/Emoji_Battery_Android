import 'package:get/get.dart';

import 'app_strings.dart';

/// Copy for the Accessibility Permission sheet.
class PermissionStrings {
  PermissionStrings._();

  static String get title => ('Accessibility Permission').tr;
  static String get intro =>
      ('This app requires Accessibility Service permission to enable custom battery and status bar features.').tr;
  static String get usedFor => ('The AccessibilityService is used to:').tr;
  static List<String> get bullets => (const <String>[
    'Detect and align system UI elements (such as the status bar)',
    'Display customized battery icons and visual overlays correctly on the screen',
    'Show emoji batteries, animations and the notch on top of other apps',
  ]).map((text) => text.tr).toList();
  static String get privacy =>
      ('We do not collect, store or share any personal data through this service. '
              'You can turn it off at any time in your device settings.')
          .tr;
  static String get agreeTerms => ('I have read and agree terms of service').tr;
  static String get agree => ('Agree').tr;
  static String get close => ('Close').tr;
  static String get petTitle => ('Enable Pet On Screen').tr;
  static String get petIntro =>
      ('Your pet can only walk on your screen after the Accessibility permission is turned on. Allow it to see your pet.')
          .tr;
  static String get enabled => ('Emoji battery enabled').tr;
  static String get enableInSettings =>
      'Turn on "@app" in Accessibility to start'.trParams({'app': AppStrings.appName});
}
