import 'dart:async';

import 'package:get/get.dart';

import '../../../data/ad_keys.dart';
import '../../../data/services/ad_service.dart';
import '../../../data/services/analytics_events.dart';
import '../../../data/services/analytics_service.dart';
import '../../../data/services/app_state_service.dart';
import '../../../data/services/overlay_service.dart';
import '../../../data/services/subscription_service.dart';
import '../../../data/uninstall_strings.dart';
import '../../../helper/app_toast.dart';
import '../../../routes/app_pages.dart';
import '../../main/controllers/main_controller.dart';

/// Starts the ad SDK when this flow opens straight from the launcher shortcut (the splash, which normally does it,
/// is skipped). Safe to call repeatedly; premium users get no ads.
Future<void> startUninstallAds() async {
  // Normally already done by the splash this flow comes from; idempotent.
  await SubscriptionService.maybe?.init();
  if (AppStateService.to.isPremium.value) return;
  await AdService.maybe?.init();
}

/// "Sorry to see you go" screen. Every button except "Still want to uninstall" opens Home, and Home shows its usual
/// open paywall (`app_open`, same as a returning launch) — closing it reveals Home, never this screen again.
class UninstallController extends GetxController {
  bool _busy = false;

  @override
  void onReady() {
    super.onReady();
    AnalyticsService.logEvent(AnalyticsEvents.uninstallShow);
    unawaited(startUninstallAds());
  }

  void keepApp() {
    if (_busy) return;
    _busy = true;
    AnalyticsService.logEvent(AnalyticsEvents.uninstallKeep);
    Get.offAllNamed(Routes.main, arguments: {MainShellController.showAppOpenPaywallArg: true});
  }

  void stillUninstall() {
    if (_busy) return;
    AnalyticsService.logEvent(AnalyticsEvents.uninstallStill);
    Get.offNamed(Routes.uninstallReason);
  }

  void goHome() => Get.offAllNamed(Routes.main);
}

/// "Why do you uninstall?" screen: a reason is required, then an interstitial, then the app's system settings.
class UninstallReasonController extends GetxController {
  final selected = RxnString();
  bool _busy = false;

  void select(String id) => selected.value = id;

  void cancel() {
    AnalyticsService.logEvent(AnalyticsEvents.uninstallCancel);
    Get.offAllNamed(Routes.main);
  }

  Future<void> confirm() async {
    final reason = selected.value;
    if (reason == null) {
      AnalyticsService.logEvent(AnalyticsEvents.uninstallNoReason);
      showAppToast(UninstallStrings.pickReason, success: false);
      return;
    }
    if (_busy) return;
    _busy = true;
    try {
      AnalyticsService.logEvent(AnalyticsEvents.uninstallReason(reason));
      // Never blocks: no ad / SDK not ready / premium → straight on.
      await AdService.maybe?.showCountedInterstitial(AdKey.interstitialUninstall);
      await OverlayService.openAppSettings();
      // Behind App info: coming back to the app shows Home, not this screen.
      Get.offAllNamed(Routes.main);
    } finally {
      _busy = false;
    }
  }
}
