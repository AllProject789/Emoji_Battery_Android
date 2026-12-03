import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:purchases_flutter/purchases_flutter.dart' show StoreProduct;

import 'analytics_events.dart';
import 'remote_config_service.dart';

/// Thin, never-throwing wrapper around Firebase Analytics.
///
/// Collection is ON in release builds only, so debug runs never pollute real data
/// (set [collectInDebug] to true locally to see events in Firebase DebugView).
/// Every event is also printed as `[Analytics] …` in debug builds.
class AnalyticsService with WidgetsBindingObserver {
  AnalyticsService._();

  static const collectInDebug = false;
  static bool _ready = false;
  static final _lifecycle = AnalyticsService._();

  static bool get isReady => _ready;

  /// Call once from `main()` after `Firebase.initializeApp()`.
  static Future<void> initialize() async {
    try {
      if (Firebase.apps.isEmpty) return;
      await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(!kDebugMode || collectInDebug);
      _ready = true;
      WidgetsBinding.instance.addObserver(_lifecycle);
    } catch (e) {
      debugPrint('[Analytics] init failed: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) logEvent(AnalyticsEvents.appForeground);
    if (state == AppLifecycleState.paused) logEvent(AnalyticsEvents.appBackground);
  }

  static Future<void> logEvent(String name, {Map<String, Object>? params}) async {
    if (kDebugMode) debugPrint('[Analytics] $name${params == null || params.isEmpty ? '' : ' $params'}');
    if (!_ready) return;
    try {
      assert(name.length <= AnalyticsEvents.maxLength, 'Analytics event "$name" is longer than 40 chars');
      await FirebaseAnalytics.instance.logEvent(name: name, parameters: params);
    } catch (_) {
      // Best effort — analytics must never break the app.
    }
  }

  /// Sticky properties for slicing in BigQuery / audiences (set after the user picks them).
  static Future<void> setUserProperty(String name, String? value) async {
    if (!_ready) return;
    try {
      await FirebaseAnalytics.instance.setUserProperty(name: name, value: value);
    } catch (_) {}
  }

  /// Firebase's standard `purchase` event (revenue/ROAS reporting) for every successful purchase, plus — Android,
  /// free trial only, behind `event_key.isFirebaseFreeTrial` — the custom trial event (`FreeTrialTest`). Same as
  /// nutrition_tracker's `AnalyticsService.logPurchase`.
  static Future<void> logPurchase(StoreProduct product, {required bool isFreeTrial}) async {
    try {
      final intro = product.introductoryPrice;
      final price = (intro != null && intro.price > 0) ? intro.price : product.price;
      final currency = product.currencyCode;
      debugPrint(
        '[Analytics] purchase product=${product.identifier} price=$price $currency trial=$isFreeTrial '
        'period=${product.subscriptionPeriod}',
      );
      if (_ready) {
        await FirebaseAnalytics.instance.logPurchase(
          currency: currency,
          value: price,
          items: [AnalyticsEventItem(itemId: product.identifier, itemName: product.title, price: price)],
          parameters: {
            'is_free_trial': isFreeTrial ? 'true' : 'false',
            'subscription_period': product.subscriptionPeriod ?? 'unknown',
          },
        );
      }
      if (isFreeTrial && RemoteConfigService.isFirebaseFreeTrialEnabled) {
        await logEvent(
          RemoteConfigService.firebaseFreeTrialEventName,
          params: {'value': price, 'currency': currency, 'product_id': product.identifier},
        );
      }
    } catch (e) {
      debugPrint('[Analytics] logPurchase failed: $e');
    }
  }
}
