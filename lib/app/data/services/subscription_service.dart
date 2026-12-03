import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../helper/revenuecat_paywall_warmup.dart';
import '../paywall_placements.dart';
import '../translations/app_translations.dart';
import 'adjust_events_service.dart';
import 'app_state_service.dart';
import 'facebook_events_service.dart';
import 'paywall_preloader.dart';
import 'storage_service.dart';
import 'analytics_service.dart';
import 'overlay_service.dart';

/// RevenueCat plumbing (see docs/REVENUECAT.md): SDK setup, premium entitlement -> [AppStateService.isPremium]
/// (ads and placements already gate on that), offering preload for the dashboard-designed paywall.
/// No products are hard-coded; everything comes from the dashboard Offering.
class SubscriptionService extends GetxService {
  static SubscriptionService? get maybe =>
      Get.isRegistered<SubscriptionService>() ? Get.find<SubscriptionService>() : null;

  /// RevenueCat Android public SDK key.
  static const androidApiKey = 'goog_wRSYvulezIXpYewiPoPAOGqwSHO';

  /// Entitlement id the dashboard must attach every subscription product to.
  static const entitlementId = 'premium';

  static const _timeout = Duration(seconds: 15);

  /// True once Purchases.configure succeeded.
  final RxBool configured = false.obs;

  late final PaywallPreloader<Offering> preloader = PaywallPreloader<Offering>(fetch: _fetchOffering);

  Future<void>? _initFuture;

  /// Offering data alone does not mean the native hero image is ready to display.
  Future<bool> preparePaywallImages(Offering offering) => OverlayService.preparePaywallImages(offering.identifier);
  String? _appliedPaywallLocale;
  Future<void> _localeUpdate = Future.value();

  /// Match the dashboard's regional variants; unsupported saved languages use the app's English fallback.
  static String get paywallLocale {
    final code = AppTranslations.localeFor(StorageService.languageCode).languageCode;
    return switch (code) {
      'en' => 'en-US',
      'pt' => 'pt-BR',
      _ => code,
    };
  }

  /// GetX's locale does not propagate to RevenueCat's native UI. Serialize changes before displaying a paywall.
  Future<void> syncPaywallLocale() {
    return _localeUpdate = _localeUpdate.then((_) async {
      if (!configured.value) return; // init reads the saved language when the SDK becomes ready
      final locale = paywallLocale;
      if (_appliedPaywallLocale == locale) return;
      try {
        RevenueCatPaywallWarmup.cancel();
        await Purchases.overridePreferredUILocale(locale).timeout(_timeout);
        _appliedPaywallLocale = locale;
        preloader.clear();
        debugPrint('[Paywall] UI locale=$locale');
      } catch (e) {
        debugPrint('[Paywall] locale sync failed: $e');
      }
    });
  }

  /// Shared startup check: callers can wait for the customer status before starting ads.
  Future<void> init() => _initFuture ??= _init();

  Future<void> _init() async {
    if (!Platform.isAndroid) return;
    try {
      await Purchases.setLogLevel(LogLevel.warn);
      final locale = paywallLocale;
      await Purchases.configure(PurchasesConfiguration(androidApiKey)..preferredUILocaleOverride = locale);
      _appliedPaywallLocale = locale;
      configured.value = true;
      await syncPaywallLocale(); // language may have changed while configure was pending
      debugPrint('[Paywall] init: RevenueCat configured');
      Purchases.addCustomerInfoUpdateListener(applyCustomerInfo);
      // Attribution links (fail-soft, ignore results).
      unawaited(FacebookEventsService.linkToRevenueCat());
      unawaited(AdjustEventsService.linkToRevenueCat());
      // Offerings first (does not wait for the customer round trip), customer info in parallel.
      preloader.preload(PaywallPlacements.preload);
      // No off-screen warm-up mount any more: its hidden WebView paywall made app start lag (Redmi), and the real
      // route already has the offering + images cached by the preloader.
      applyCustomerInfo(await Purchases.getCustomerInfo().timeout(_timeout));
    } catch (e) {
      debugPrint('[Paywall] init failed: $e');
    }
  }

  /// Folds a [CustomerInfo] into the app-wide premium flag. Returns whether the user is premium.
  bool applyCustomerInfo(CustomerInfo info) {
    final premium = hasPremium(info);
    if (Get.isRegistered<AppStateService>() && AppStateService.to.isPremium.value != premium) {
      AppStateService.to.isPremium.value = premium;
      debugPrint('[Paywall] premium=$premium');
    }
    return premium;
  }

  static bool hasPremium(CustomerInfo info) => info.entitlements.active.containsKey(entitlementId);

  Future<Offering?> _fetchOffering(String placement) async {
    if (!configured.value) return null;
    Offering? offering;
    try {
      offering = await Purchases.getCurrentOfferingForPlacement(placement);
    } catch (e) {
      debugPrint('[Paywall] placement=$placement lookup threw: $e (using current offering)');
    }
    offering ??= (await Purchases.getOfferings()).current;
    // Empty offering (products not created yet) = not presentable.
    if (offering == null || offering.availablePackages.isEmpty) return null;
    return offering;
  }

  /// Re-reads the customer (after the native paywall closes) and applies it. Null when unavailable.
  Future<CustomerInfo?> refreshInfo() async {
    if (!configured.value) return null;
    try {
      final info = await Purchases.getCustomerInfo().timeout(_timeout);
      applyCustomerInfo(info);
      return info;
    } catch (e) {
      debugPrint('[Paywall] refresh failed: $e');
      return null;
    }
  }

  /// Restore purchases (e.g. a Settings row). Returns whether premium is active afterwards.
  Future<bool> restore() async {
    if (!configured.value) return false;
    try {
      return applyCustomerInfo(await Purchases.restorePurchases().timeout(_timeout));
    } catch (e) {
      debugPrint('[Paywall] restore failed: $e');
      return false;
    }
  }

  /// Purchase attribution for Facebook/Adjust, called from the paywall purchase-success path. The product is the
  /// one behind the active premium entitlement, looked up in the presented [offering].
  Future<void> logPurchaseAttribution(CustomerInfo info, Offering offering) async {
    final entitlement = info.entitlements.active[entitlementId];
    if (entitlement == null) return;
    final id = entitlement.productIdentifier.split(':').first;
    for (final package in offering.availablePackages) {
      if (package.storeProduct.identifier.split(':').first != id) continue;
      final isTrial = entitlement.periodType == PeriodType.trial;
      unawaited(FacebookEventsService.logPurchase(package.storeProduct, isFreeTrial: isTrial));
      unawaited(AdjustEventsService.logPurchase(package.storeProduct, isFreeTrial: isTrial));
      unawaited(AnalyticsService.logPurchase(package.storeProduct, isFreeTrial: isTrial));
      return;
    }
    debugPrint('[Paywall] attribution skipped: product $id not in offering ${offering.identifier}');
  }
}
