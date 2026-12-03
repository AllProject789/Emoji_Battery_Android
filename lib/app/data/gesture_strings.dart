import 'package:get/get.dart';

class GestureStrings {
  GestureStrings._();
  static String get title => ('Gesture').tr;
  static String get hint => ('Use gestures in the status bar for custom actions').tr;
  static String get permission => ('Enable emoji battery and Accessibility permission to use gestures.').tr;
  static String get selectAction => ('Select Action').tr;
  static String get selectApp => ('Select App').tr;
  static String get changeApp => ('Change app').tr;
  static String get noApps => ('No launchable apps found. Try again.').tr;
  static String get unavailable => ('Selected app is no longer available').tr;
  static Map<String, String> get gestures => (const <String, String>{
    'tap': 'Single-tap action',
    'down': 'Swipe down action',
    'right': 'Swipe right action',
  }).map((key, value) => MapEntry(key, value.tr));
  static Map<String, String> get actions => (const <String, String>{
    'open_app': 'Open App',
    'none': 'Do nothing',
    'back': 'Back',
    'home': 'Home',
    'recents': 'Recents',
    'notifications': 'Notifications',
    'quick_settings': 'Quick settings',
    'power': 'Power dialog',
    'lock': 'Lock screen',
  }).map((key, value) => MapEntry(key, value.tr));
}
