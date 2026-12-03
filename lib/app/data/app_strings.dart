import 'package:get/get.dart';

/// Shared copy used across modules. Module-specific copy lives in its own
/// `<module>_strings.dart` next to this file (e.g. home_strings.dart),
/// same pattern as nutrition_tracker.
class AppStrings {
  AppStrings._();

  static const appName = 'Emoji Battery and Icon Changer';

  /// Short brand title for tight spots (Home app bar); the full [appName] wraps badly there.
  static const shortName = 'Emoji Battery';

  // Common
  static String get rewardUnavailable => ('No ad available. Please try again.').tr;
  static String get apply => ('Apply').tr;
  static String get viewMore => ('View More').tr;
  static String get seeMore => ('See more').tr;
  static String get close => ('Close').tr;
  static String get next => ('Next').tr;
  static String get start => ('Start').tr;
  static String get turnedOff => ('Turned off').tr;
  static String get appliedSuccess => ('Your battery icon has set successfully!').tr;
  static String get enableFirst => ('Enable emoji battery first').tr;
  static String get comingSoon => ('Coming soon ✨').tr;

  // Enable card (header of all 3 tabs)
  static String get enableToBegin => ('Enable emoji battery to begin').tr;
  static String get enableOrDisable => ('Enable or disable the emoji battery').tr;
  static String get keepAliveText => ('Keep emoji battery on after closing the app').tr;
  static String get setUp => ('Set up').tr;
  static String get applyAnyFirst => ('Apply any battery first').tr;

  // Unlock sheet
  static String get unlockTitle => ('Unlock Items').tr;
  static String get getItFree => ('Get it Free').tr;
  static String get loadingAd => ('Loading ad…').tr;
  static String get getAllStyles => ('Get All Styles').tr;
  static String get premiumComingSoon => ('Premium is coming soon ✨').tr;

  // Ads and returning-user screen
  static String get welcomeBack => 'Welcome back!'.tr;
  static String get batteryWaiting => 'Your cute battery is waiting'.tr;
  static String get loadingAdResume => 'Loading ad...'.tr;
  static String get adLoadingCuteness => 'A little cuteness while you wait'.tr;
  static String get loadingAds => 'Loading ads...'.tr;
  static String get adUnavailableFree => 'Ad not available right now — enjoy it free 💗'.tr;
  static String get nativeAd => 'Native ad'.tr;
  static String get bannerAd => 'Banner ad'.tr;
  static String get adLabel => 'Ad'.tr;
  static String get adBadge => 'AD'.tr;
}
