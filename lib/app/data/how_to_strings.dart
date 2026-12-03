import 'package:get/get.dart';

import 'app_strings.dart';

/// Reference-matched three-step Accessibility guide, using our real service label.
class HowToStrings {
  HowToStrings._();
  static String get title => ('How to enable').tr;
  static const serviceName = AppStrings.appName;
  static String get step1 => '1. Select @section in Accessibility settings.'.tr;
  static String get downloadedApps => ('Downloaded Apps').tr;
  static String get step2 => '2. Select @section'.tr;
  static String get step3 => ('3. Turn On').tr;
  static String get accessibility => ('Accessibility').tr;
  static String get advanced => ('Advanced settings').tr;
  static String get downloadedAppsRow => ('Downloaded apps').tr;
  static String get oneService => ('1 service').tr;
  static String get off => ('Off').tr;
  static String get on => ('On').tr;
  static String get goToSetting => ('Go to settings').tr;
}
