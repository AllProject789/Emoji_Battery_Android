import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('event_key defaults match nutrition_tracker (Android) and every switch is on', () async {
    await RemoteConfigService.initialize(
      loadJson: () async => '{"initialFlowAds":{},"preloadAds":{},"googleAdsPriority":{}}',
    );
    expect(RemoteConfigService.fbTrialEventName, 'trial');
    expect(RemoteConfigService.fbSubscriptionEventName, 'subscription');
    expect(RemoteConfigService.firebaseFreeTrialEventName, 'FreeTrialTest');
    expect(RemoteConfigService.isFbFreeTrialEnabled, isTrue);
    expect(RemoteConfigService.isFbSubscribeEnabled, isTrue);
    expect(RemoteConfigService.isFbAdsImpressionEnabled, isTrue);
    expect(RemoteConfigService.isFirebaseFreeTrialEnabled, isTrue);
  });

  test('event_key can be overridden from the remote JSON', () async {
    await RemoteConfigService.initialize(
      loadJson: () async =>
          '{"initialFlowAds":{},"preloadAds":{},"googleAdsPriority":{},"event_key":{"FBFreeTrial":"Trial","isFBSubscribe":false}}',
    );
    expect(RemoteConfigService.fbTrialEventName, 'Trial');
    expect(RemoteConfigService.isFbSubscribeEnabled, isFalse);
    expect(RemoteConfigService.fbSubscriptionEventName, 'subscription');
  });
}
