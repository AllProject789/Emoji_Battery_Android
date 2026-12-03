import 'dart:convert';
import 'dart:io' show Platform;

import 'package:facebook_app_events/facebook_app_events.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' show PrecisionType;
import 'package:purchases_flutter/purchases_flutter.dart';

import 'remote_config_service.dart';

/// Thin Meta App Events wrapper (same shape as nutrition_tracker). Static, fire-and-forget, never throws.
/// App id / client token come from `res/values/strings.xml` + the manifest meta-data; no init call is needed.
/// Every event is also printed as `[Facebook] event=… params=…`.
class FacebookEventsService {
  FacebookEventsService._();

  static FacebookAppEvents? _eventsOrNull;
  static FacebookAppEvents get _events => _eventsOrNull ??= FacebookAppEvents();

  /// Android only. Call once from main(); logs the anonymous id so the SDK hand-off is visible.
  static Future<void> initialize() async {
    if (!Platform.isAndroid) return;
    try {
      final id = await _events.getAnonymousId();
      debugPrint('[Facebook] init ok anonymousId=$id');
    } catch (e) {
      debugPrint('[Facebook] init failed: $e');
    }
  }

  /// Generic event, used by [logPurchase] and available for anything else.
  static Future<void> logEvent(String name, {double? valueToSum, Map<String, dynamic>? parameters}) async {
    if (!Platform.isAndroid) return;
    try {
      debugPrint('[Facebook] event=$name value=$valueToSum params=$parameters');
      await _events.logEvent(name: name, valueToSum: valueToSum, parameters: parameters);
      debugPrint('[Facebook] event=$name logged');
    } catch (e) {
      debugPrint('[Facebook] event=$name failed: $e');
    }
  }

  /// Call after a paywall/RevenueCat purchase succeeds. [isFreeTrial] is the real outcome of the transaction.
  static Future<void> logPurchase(StoreProduct product, {required bool isFreeTrial}) async {
    try {
      final intro = product.introductoryPrice;
      final price = (intro != null && intro.price > 0) ? intro.price : product.price;
      // Same as nutrition_tracker (Android): names + on/off switches come from Remote Config `event_key`.
      if (!(isFreeTrial ? RemoteConfigService.isFbFreeTrialEnabled : RemoteConfigService.isFbSubscribeEnabled)) {
        debugPrint('[Facebook] ${isFreeTrial ? 'free trial' : 'subscribe'} event disabled by remote config');
        return;
      }
      final eventName = isFreeTrial
          ? RemoteConfigService.fbTrialEventName
          : RemoteConfigService.fbSubscriptionEventName;
      await logEvent(
        eventName,
        valueToSum: price,
        parameters: {
          'event_name': eventName,
          'fb_description': product.description,
          'fb_currency': product.currencyCode,
          'fb_iap_subs_period': product.subscriptionPeriod ?? 'unknown',
          'fb_content_id': product.identifier,
          'value': price,
        },
      );
    } catch (e) {
      debugPrint('[Facebook] logPurchase failed: $e');
    }
  }

  /// Links the Facebook anonymous id to the RevenueCat customer (call after Purchases is configured).
  static Future<void> linkToRevenueCat() async {
    if (!Platform.isAndroid) return;
    try {
      final id = await _events.getAnonymousId();
      if (id == null || id.isEmpty) {
        debugPrint('[Facebook] linkToRevenueCat: no anonymous id yet');
        return;
      }
      await Purchases.setFBAnonymousID(id);
      debugPrint('[Facebook] linkToRevenueCat: linked $id');
    } catch (e) {
      debugPrint('[Facebook] linkToRevenueCat failed: $e');
    }
  }

  /// Fires Facebook's `AdImpression` with the real ad revenue — called from every AdMob `onPaidEvent`
  /// (interstitial, rewarded, app-open, native, banner; see AdService). Same shape as nutrition_tracker:
  /// value converted with the shared `EVENTS_CURRENCY_VALUE_TODAY_FACEBOOK` table (target currency VND),
  /// falling back to AdMob's own currency/value when the table is missing.
  static Future<void> logAdImpression({
    required String adType,
    required String placement,
    required String currencyCode,
    required double valueMicros,
    required PrecisionType precision,
    required String adUnitId,
    required String adPlatform,
  }) async {
    if (!Platform.isAndroid || !RemoteConfigService.isFbAdsImpressionEnabled) return;
    try {
      final (value, currency) = convertCurrency(valueMicros / 1000000.0, currencyCode);
      debugPrint(
        '[Facebook] AdImpression type=$adType placement=$placement value=$value $currency '
        '(admob=${valueMicros / 1000000.0} $currencyCode precision=${precision.name}) unit=$adUnitId platform=$adPlatform',
      );
      await logEvent(
        'AdImpression',
        valueToSum: value,
        parameters: {
          'fb_currency': currency,
          'fb_content_type': adType,
          'fb_description': placement,
          'fb_content_id': adUnitId,
          'ad_platform': adPlatform,
        },
      );
    } catch (e) {
      debugPrint('[Facebook] AdImpression failed: $e');
    }
  }

  /// `price` in [sourceCurrency] → (value, currency) in the rate table's target currency (VND).
  /// Table: `{"<any>": …, "vnd": {"usd": rate, "inr": rate, …}}`; converted = price / rate.
  @visibleForTesting
  static (double, String) convertCurrency(double price, String sourceCurrency, {String? tableJson}) {
    try {
      final table = jsonDecode(tableJson ?? RemoteConfigService.eventsCurrencyValueTodayFacebook);
      if (table is! Map<String, dynamic> || table.keys.length < 2) return (price, sourceCurrency.toUpperCase());
      final target = table.keys.elementAt(1);
      final rates = table[target];
      if (rates is! Map) return (price, sourceCurrency.toUpperCase());
      final rate = rates[sourceCurrency.toLowerCase()];
      if (rate is! num || rate == 0) return (price, sourceCurrency.toUpperCase());
      final converted = price / rate.toDouble();
      debugPrint(
        '[Facebook] currency $price ${sourceCurrency.toUpperCase()} -> $converted ${target.toUpperCase()} (rate=$rate)',
      );
      return (converted, target.toUpperCase());
    } catch (e) {
      debugPrint('[Facebook] currency conversion failed: $e');
      return (price, sourceCurrency.toUpperCase());
    }
  }
}
