import 'dart:async';
import 'dart:io' show Platform;

import 'package:adjust_sdk/adjust.dart';
import 'package:adjust_sdk/adjust_config.dart';
import 'package:adjust_sdk/adjust_event.dart';
import 'package:adjust_sdk/adjust_event_failure.dart';
import 'package:adjust_sdk/adjust_event_success.dart';
import 'package:adjust_sdk/adjust_session_failure.dart';
import 'package:adjust_sdk/adjust_session_success.dart';
import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../ad_ids.dart';

/// Thin Adjust wrapper (same shape as nutrition_tracker, Android only). Never throws.
/// Sandbox + verbose in debug builds, production + suppressed in release.
/// Every init/event is printed as `[Adjust] …`.
class AdjustEventsService {
  AdjustEventsService._();

  static const appToken = 'pquvpkoo3sow';
  static const trialEventToken = 'maj8y2';
  static const purchaseEventToken = '56bw5u';

  /// Ad-revenue ("revenue") event token.
  static const adImpressionEventToken = 'peyo1j';

  static bool _initialized = false;

  /// Completes when Adjust has registered this device (session accepted). TEMP verification waits for it,
  /// otherwise events fail with "Device not found".
  static final Completer<void> _sessionReady = Completer<void>();

  static void initialize() {
    if (!Platform.isAndroid) return;
    try {
      final environment = kDebugMode ? AdjustEnvironment.sandbox : AdjustEnvironment.production;
      final config = AdjustConfig(appToken, environment);
      config.logLevel = kDebugMode ? AdjustLogLevel.verbose : AdjustLogLevel.suppress;
      config.eventSuccessCallback = _onSuccess;
      config.eventFailureCallback = _onFailure;
      config.sessionSuccessCallback = (AdjustSessionSuccess s) {
        debugPrint('[Adjust] session SUCCESS adid=${s.adid}');
        if (!_sessionReady.isCompleted) _sessionReady.complete();
      };
      config.sessionFailureCallback = (AdjustSessionFailure f) =>
          debugPrint('[Adjust] session FAILURE message=${f.message} willRetry=${f.willRetry}');
      Adjust.initSdk(config);
      _initialized = true;
      debugPrint('[Adjust] init ok appToken=$appToken environment=$environment');
    } catch (e) {
      _initialized = false;
      debugPrint('[Adjust] init failed: $e');
    }
  }

  static Future<void> linkToRevenueCat() async {
    if (!_initialized) return;
    try {
      final adid = await Adjust.getAdid();
      if (adid == null || adid.isEmpty) {
        debugPrint('[Adjust] linkToRevenueCat skipped: no ADID yet');
        return;
      }
      await Purchases.setAdjustID(adid);
      debugPrint('[Adjust] linkToRevenueCat: linked ADID $adid');
    } catch (e) {
      debugPrint('[Adjust] linkToRevenueCat failed: $e');
    }
  }

  /// Call after a paywall/RevenueCat purchase succeeds. Fires the trial or purchase token.
  static Future<void> logPurchase(StoreProduct product, {required bool isFreeTrial}) async {
    if (!_initialized) {
      debugPrint('[Adjust] logPurchase skipped: SDK not initialized');
      return;
    }
    try {
      final intro = product.introductoryPrice;
      final price = (intro != null && intro.price > 0) ? intro.price : product.price;
      debugPrint(
        '[Adjust] purchase product=${product.identifier} trial=$isFreeTrial price=$price '
        '${product.currencyCode} period=${product.subscriptionPeriod}',
      );
      _fire(isFreeTrial ? trialEventToken : purchaseEventToken, price, product.currencyCode);
    } catch (e) {
      debugPrint('[Adjust] logPurchase failed: $e');
    }
  }

  /// Ad revenue from an AdMob paid event. Skipped for Google test ads.
  static Future<void> logAdImpression({required double valueMicros, required String currencyCode}) async {
    if (!Platform.isAndroid || AdIds.isTestMode) return;
    if (!_initialized) {
      debugPrint('[Adjust] logAdImpression skipped: SDK not initialized');
      return;
    }
    try {
      _fire(adImpressionEventToken, valueMicros / 1000000.0, currencyCode.toUpperCase());
    } catch (e) {
      debugPrint('[Adjust] logAdImpression failed: $e');
    }
  }

  /// TEMP (event verification): fires the trial, purchase and ad-revenue tokens once, directly. Remove after Adjust verifies.
  static Future<void> sendVerificationEvents({bool trialOnly = false}) async {
    if (!_initialized) {
      debugPrint('[Adjust] verification skipped: SDK not initialized');
      return;
    }
    await _sessionReady.future.timeout(const Duration(seconds: 60), onTimeout: () {});
    if (!_sessionReady.isCompleted) debugPrint('[Adjust] verification: no session success after 60 s, sending anyway');
    _fire(trialEventToken, 440.0, 'INR');
    if (!trialOnly) {
      _fire(purchaseEventToken, 890.0, 'INR');
      _fire(adImpressionEventToken, 0.01, 'USD');
    }
    debugPrint('[Adjust] verification events sent (trial, purchase, adImpression)');
  }

  static void _fire(String token, double value, String currency) {
    final event = AdjustEvent(token);
    event.setRevenue(value, currency);
    Adjust.trackEvent(event);
    debugPrint('[Adjust] event token=$token revenue=$value $currency handed to SDK');
  }

  static void _onSuccess(AdjustEventSuccess s) =>
      debugPrint('[Adjust] event SUCCESS token=${s.eventToken} message=${s.message} adid=${s.adid}');

  static void _onFailure(AdjustEventFailure f) => debugPrint(
    '[Adjust] event FAILURE token=${f.eventToken} message=${f.message} willRetry=${f.willRetry} adid=${f.adid}',
  );
}
