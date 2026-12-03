import 'package:get/get.dart';

/// Paywall copy (English fallback when a language has no entry).
class PaywallStrings {
  PaywallStrings._();

  static String get loading => 'Loading…'.tr;
  static String get unavailable => 'Premium is not available right now. Please try again later.'.tr;
  static String get unlocked => 'Purchase successful, enjoy! 🎉'.tr;
  static String get restored => 'Purchases restored 🎉'.tr;
  static String get failed => 'Purchase failed. Please try again.'.tr;
}
