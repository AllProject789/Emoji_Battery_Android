import 'package:get/get.dart';

/// Copy for the launcher "Uninstall" shortcut screens (Sorry + Why-uninstall).
class UninstallStrings {
  UninstallStrings._();

  static String get sorryTitle => ('Sorry to see you go!').tr;
  static String get iconWrong => ('Icon looks misplaced').tr;
  static String get fixIt => ('Fix it').tr;
  static String get downloadFailed => ('Something did not load').tr;
  static String get tryAgain => ('Try again').tr;
  static String get keepApp => ('Keep the app').tr;
  static String get stillUninstall => ('Still want to uninstall').tr;

  static String get whyTitle => ('Why do you uninstall?').tr;
  static String get pickReason => ('Please select a reason first').tr;
  static String get cancel => ('Cancel').tr;
  static String get uninstall => ('Uninstall').tr;

  /// id (analytics, ≤ 12 chars) → label.
  static List<(String, String)> get reasons => [
    ('NOT_FUN', ('Not fun enough').tr),
    ('HARD_USE', ('Hard to use').tr),
    ('TOO_ADS', ('Too many ads').tr),
    ('NOT_NEEDED', ('No longer needed').tr),
    ('OTHER', ('Other').tr),
  ];
}
