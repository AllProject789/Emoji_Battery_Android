import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart' show Offering;
import 'package:get/get.dart';

import '../Widgets/ad_loading_dialog.dart';
import '../data/paywall_strings.dart';
import '../data/services/ad_service.dart';
import '../data/services/analytics_events.dart';
import '../data/services/analytics_service.dart';
import '../data/services/app_state_service.dart';
import '../data/services/notification_service.dart';
import '../data/services/subscription_service.dart';
import '../modules/paywall/controllers/paywall_controller.dart';
import '../routes/app_pages.dart';
import 'app_toast.dart';
import 'revenuecat_paywall_warmup.dart';

bool _presenting = false;

/// How long the automatic app-open paywall waits for an offering that is not preloaded yet (offline → skip quietly).
const _autoWait = Duration(seconds: 3);

/// The ONE entry point for every premium button (Settings banner, header crown, "Get All Styles").
/// [source] = the RevenueCat placement id (see PaywallPlacements). Shows RevenueCat's dashboard-designed
/// paywall (embedded in /paywall, our delayed close X). Cached offerings open immediately; pending requests
/// use [onLoadingChanged] for an inline entry loader, or the loading card when no callback is supplied (8 s timeout).
/// Unavailable plans show a toast only for a user-initiated open. Returns true when the user is premium after.
///
/// [auto] = shown by the app itself (every open after the first session), not by a tap: never shows the loading card
/// (waits at most [_autoWait] quietly), and an unavailable/offline paywall is skipped without a toast.
Future<bool> presentPaywall({required String source, bool auto = false, ValueChanged<bool>? onLoadingChanged}) async {
  if (_presenting) {
    debugPrint('[Paywall] presentPaywall: already presenting, ignored');
    return AppStateService.to.isPremium.value;
  }
  _presenting = true;
  NotificationService.deferPermissionPrompt = true; // never put the OS prompt on top of the paywall
  try {
    onLoadingChanged?.call(true);
    return await _present(source, auto: auto, onLoadingChanged: onLoadingChanged);
  } finally {
    onLoadingChanged?.call(false);
    NotificationService.deferPermissionPrompt = false;
    _presenting = false;
  }
}

Future<bool> _present(String source, {bool auto = false, ValueChanged<bool>? onLoadingChanged}) async {
  debugPrint('[Paywall] ${auto ? 'auto' : 'tap'} source=$source');
  if (AppStateService.to.isPremium.value) {
    debugPrint('[Paywall] already premium, nothing to show');
    return true;
  }
  final subs = SubscriptionService.maybe;
  if (subs != null && !subs.configured.value) {
    // Splash started RevenueCat ~2 s ago; give a slow configure a short grace period before skipping.
    unawaited(subs.init());
    final deadline = DateTime.now().add(auto ? _autoWait : const Duration(seconds: 8));
    while (!subs.configured.value && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
  }
  if (subs == null || !subs.configured.value) {
    debugPrint('[Paywall] SDK not configured -> unavailable');
    AnalyticsService.logEvent(AnalyticsEvents.paywallFailed(source));
    if (!auto) showAppToast(PaywallStrings.unavailable, success: false);
    return false;
  }
  await subs.syncPaywallLocale();
  final Offering? offering = auto
      ? await subs.preloader.obtain(source).timeout(_autoWait, onTimeout: () => null)
      : await subs.preloader.obtain(
          source,
          onWait: () {
            debugPrint(
              '[Paywall] offering still loading (${onLoadingChanged == null ? 'loading card' : 'inline loader'})',
            );
            if (onLoadingChanged == null) showAdLoadingDialog(label: PaywallStrings.loading);
          },
          onDone: onLoadingChanged == null ? hideAdLoadingDialog : null,
        );
  final imagesReady = offering != null && await subs.preparePaywallImages(offering);
  if (offering == null || !imagesReady) {
    debugPrint('[Paywall] offering or images unavailable -> ${auto ? 'skip quietly' : 'toast'}');
    AnalyticsService.logEvent(AnalyticsEvents.paywallFailed(source));
    if (!auto) showAppToast(PaywallStrings.unavailable, success: false);
    return false;
  }
  AnalyticsService.logEvent(AnalyticsEvents.paywallOpen(source));
  debugPrint('[Paywall] open source=$source offering=${offering.identifier}');
  // Opening the paywall hides the warm-up view (never two embedded paywalls at once).
  RevenueCatPaywallWarmup.cancel();
  // Coming back from a store sheet is not a "come back to the app" moment: no Welcome Back / app-open ad.
  AdService.maybe?.skipNextAppOpen();
  // Untyped: GetX builds GetPageRoute<dynamic>, so `toNamed<PaywallOutcome>` throws a route type-cast error.
  final result = await Get.toNamed(
    Routes.paywall,
    arguments: {
      'source': source,
      'offering': offering,
      'auto': auto,
      'onRendered': () => onLoadingChanged?.call(false),
    },
  );
  final outcome = result is PaywallOutcome ? result : null;
  debugPrint('[Paywall] closed outcome=$outcome');
  if (outcome == PaywallOutcome.purchased || outcome == PaywallOutcome.restored) {
    final info = await subs.refreshInfo();
    // A failed refresh must not hide the success: the paywall already applied the purchase's CustomerInfo.
    final premium = info != null ? SubscriptionService.hasPremium(info) : AppStateService.to.isPremium.value;
    if (outcome == PaywallOutcome.purchased) {
      debugPrint('[Paywall] purchased premium=$premium');
      AnalyticsService.logEvent(AnalyticsEvents.paywallPurchased(source));
      if (info != null) unawaited(subs.logPurchaseAttribution(info, offering));
    } else {
      debugPrint('[Paywall] restored premium=$premium');
      AnalyticsService.logEvent(AnalyticsEvents.paywallRestored(source));
    }
    if (premium) showAppToast(outcome == PaywallOutcome.restored ? PaywallStrings.restored : PaywallStrings.unlocked);
    return premium;
  }
  AnalyticsService.logEvent(AnalyticsEvents.paywallClosed(source));
  return AppStateService.to.isPremium.value;
}
