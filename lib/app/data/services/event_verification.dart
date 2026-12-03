import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

import 'adjust_events_service.dart';
import 'analytics_service.dart';
import 'facebook_events_service.dart';
import 'remote_config_service.dart';

/// TEMP — remove after the event sheet is verified (also the call in `main.dart`).
/// Fires the SDK-side events of the tracking sheet once, directly, with sample values:
///  Facebook: trial, subscription, AdImpression · Firebase: FreeTrialTest, purchase · Adjust: trial_sdk, Purchase_sdk, AdImpression.
/// The RevenueCat-side events (StartTrial, Subscribe, rc_trial_start, renewals…) come from RevenueCat itself.
class EventVerification {
  EventVerification._();

  static Future<void> sendAll({bool trialOnly = false}) async {
    // Never in a release/production build: these are fake events.
    if (!kDebugMode) return;
    debugPrint('[Verify] sending temporary verification events');
    // Facebook (SDK events with value).
    await FacebookEventsService.logEvent(
      RemoteConfigService.fbTrialEventName,
      valueToSum: 440.0,
      parameters: {
        'event_name': RemoteConfigService.fbTrialEventName,
        'fb_description': '',
        'fb_currency': 'INR',
        'fb_iap_subs_period': 'P1W',
        'fb_content_id': 'com.emoji.battery.and.icon.changer.week:week',
        'value': 440.0,
      },
    );
    if (!trialOnly) {
      await FacebookEventsService.logEvent(
        RemoteConfigService.fbSubscriptionEventName,
        valueToSum: 890.0,
        parameters: {
          'event_name': RemoteConfigService.fbSubscriptionEventName,
          'fb_description': '',
          'fb_currency': 'INR',
          'fb_iap_subs_period': 'P1M',
          'fb_content_id': 'com.emoji.battery.and.icon.changer.month:month',
          'value': 890.0,
        },
      );
      await FacebookEventsService.logEvent(
        'AdImpression',
        valueToSum: 0.01,
        parameters: {'fb_currency': 'USD', 'fb_content_type': 'native', 'fb_description': 'verify'},
      );
    }
    // Firebase: free trial custom event + standard purchase.
    try {
      await AnalyticsService.logEvent(
        RemoteConfigService.firebaseFreeTrialEventName,
        params: {'value': 440.0, 'currency': 'INR', 'product_id': 'com.emoji.battery.and.icon.changer.week:week'},
      );
      await FirebaseAnalytics.instance.logPurchase(
        currency: 'USD',
        value: 3.99,
        parameters: {'is_free_trial': 'false'},
      );
      debugPrint('[Verify] firebase FreeTrialTest + purchase sent');
    } catch (e) {
      debugPrint('[Verify] firebase failed: $e');
    }
    // Adjust: trial_sdk, purchase_sdk, ad revenue.
    await AdjustEventsService.sendVerificationEvents(trialOnly: trialOnly);
  }
}
