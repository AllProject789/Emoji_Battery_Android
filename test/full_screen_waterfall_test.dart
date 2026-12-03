// ignore_for_file: implementation_imports
import 'dart:async';
import 'dart:convert';

import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:google_mobile_ads/src/ad_instance_manager.dart';

class _Ads extends AdService {
  final disabled = <AdKey>{};
  @override
  bool get canShow => true;
  @override
  bool allowed(AdKey key) => !disabled.contains(key);
  @override
  List<String> unitIdsFor(AdKey key) => ['${key.key}_hi1', '${key.key}_hi2', '${key.key}_all'];
}

void main() {
  late _Ads ads;
  final attempts = <String>[];
  var successAt = 3;
  var shown = 0;
  var holdSplash = false;
  InterstitialAd? pendingSplash;
  final shownUnits = <String>[];

  setUp(() async {
    Get.testMode = true;
    await RemoteConfigService.initialize();
    ads = _Ads()..ready.value = true;
    Get.put<AdService>(ads, permanent: true);
    attempts.clear();
    shown = 0;
    holdSplash = false;
    pendingSplash = null;
    shownUnits.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (_) async => null,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      instanceManager.channel,
      (call) async {
        final args = call.arguments as Map?;
        if (['loadInterstitialAd', 'loadRewardedAd', 'loadAppOpenAd'].contains(call.method)) {
          attempts.add(args!['adUnitId'] as String);
          final ad = instanceManager.adFor(args['adId'] as int)!;
          if (holdSplash && ad is InterstitialAd && ad.adUnitId.startsWith('int_spl_flow')) {
            pendingSplash = ad;
            return null;
          }
          final succeeds = attempts.length == successAt;
          final error = LoadAdError(3, 'test', 'no fill', null);
          scheduleMicrotask(() {
            if (ad is RewardedAd) {
              succeeds ? ad.rewardedAdLoadCallback.onAdLoaded(ad) : ad.rewardedAdLoadCallback.onAdFailedToLoad(error);
            } else if (ad is InterstitialAd) {
              succeeds ? ad.adLoadCallback.onAdLoaded(ad) : ad.adLoadCallback.onAdFailedToLoad(error);
            } else if (ad is AppOpenAd) {
              succeeds ? ad.adLoadCallback.onAdLoaded(ad) : ad.adLoadCallback.onAdFailedToLoad(error);
            }
            if (!succeeds) ad.dispose();
          });
        }
        if (call.method == 'showAdWithoutView') {
          shown++;
          final ad = instanceManager.adFor(args!['adId'] as int)!;
          shownUnits.add(ad.adUnitId);
          scheduleMicrotask(() {
            if (ad is RewardedAd) ad.fullScreenContentCallback!.onAdDismissedFullScreenContent!(ad);
            if (ad is InterstitialAd) ad.fullScreenContentCallback!.onAdDismissedFullScreenContent!(ad);
            if (ad is AppOpenAd) ad.fullScreenContentCallback!.onAdDismissedFullScreenContent!(ad);
          });
        }
        return null;
      },
    );
  });

  Future<void> startSplashPreload(WidgetTester tester) async {
    // A config notification runs the same preload used at SDK startup, without real consent/network access.
    await RemoteConfigService.initialize(
      loadJson: () async => jsonEncode({
        'initialFlowAds': {'int_spl_flow': true, 'int_home': true, 'int_home_count': 2},
        'preloadAds': {'int_spl_flow': true},
      }),
    );
    ads.ready.value = true;
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 1));
  }

  Future<void> mount(WidgetTester tester) => tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(360, 800),
      builder: (_, _) => const GetMaterialApp(home: Scaffold(body: Text('Home'))),
    ),
  );

  Future<void> finish(WidgetTester tester, Future<void> flow) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await flow;
  }

  for (final interval in [2, 3]) {
    testWidgets('Home and View More battery taps share count $interval and skip first View More once', (tester) async {
      await mount(tester);
      await RemoteConfigService.initialize(
        loadJson: () async => jsonEncode({
          'initialFlowAds': {'int_battery': true, 'int_battery_count': interval},
        }),
      );
      final sources = interval == 2
          ? [
              BatteryTapSource.home,
              BatteryTapSource.home,
              BatteryTapSource.viewMore,
              BatteryTapSource.home,
              BatteryTapSource.viewMore,
              BatteryTapSource.home,
              BatteryTapSource.viewMore,
            ]
          : [
              BatteryTapSource.viewMore,
              BatteryTapSource.home,
              BatteryTapSource.viewMore,
              BatteryTapSource.home,
              BatteryTapSource.viewMore,
              BatteryTapSource.home,
              BatteryTapSource.viewMore,
            ];
      final expected = interval == 2 ? [1, 1, 1, 1, 2, 2, 3] : [0, 0, 0, 1, 1, 1, 2];
      for (var i = 0; i < sources.length; i++) {
        successAt = attempts.length + 1;
        await finish(tester, ads.showBatteryTapInterstitial(sources[i]));
        expect(shown, expected[i], reason: 'shared tap ${i + 1}, ${sources[i]}');
      }
      expect(attempts.every((unit) => unit.startsWith('int_battery_')), isTrue);
    });
  }

  testWidgets('subscription close shows every time without a count gate and respects disable', (tester) async {
    await mount(tester);
    await RemoteConfigService.initialize(
      loadJson: () async => jsonEncode({
        'initialFlowAds': {'int_sub_close': true, 'int_sub_close_count': 100},
        'preloadAds': {'int_sub_close': false},
      }),
    );
    expect(attempts, isEmpty);
    for (var i = 1; i <= 3; i++) {
      successAt = attempts.length + 1;
      await finish(tester, ads.showSubscriptionCloseInterstitial());
      expect(shown, i);
    }
    expect(attempts.every((unit) => unit.startsWith('int_sub_close_')), isTrue);
    ads.disabled.add(AdKey.interstitialSubscriptionClose);
    await ads.showSubscriptionCloseInterstitial();
    expect(attempts, hasLength(3));
  });

  testWidgets('count gate preserves cache; next eligible screen consumes it without a request', (tester) async {
    successAt = 1;
    await mount(tester);
    await startSplashPreload(tester);
    expect(attempts, ['int_spl_flow_hi1']);
    await ads.showCountedInterstitial(AdKey.interstitialHome); // count 1/2
    expect(shown, 0);
    await finish(tester, ads.showCountedInterstitial(AdKey.interstitialHome));
    expect(attempts, ['int_spl_flow_hi1']);
    expect(shownUnits, ['int_spl_flow_hi1']);
    // The cached instance is single-use; another placement requests its own units.
    successAt = 2;
    await finish(tester, ads.showCountedInterstitial(AdKey.interstitialCustomize));
    expect(attempts, ['int_spl_flow_hi1', 'int_custom_hi1']);
    expect(shown, 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('pending splash preload is reused; rapid trigger makes no duplicate request', (tester) async {
    holdSplash = true;
    await mount(tester);
    await startSplashPreload(tester);
    expect(pendingSplash, isNotNull);
    final flow = ads.showCountedInterstitial(AdKey.interstitialCustomize);
    await tester.pump(const Duration(milliseconds: 100));
    await ads.showCountedInterstitial(AdKey.interstitialIsland);
    expect(attempts, ['int_spl_flow_hi1']);
    pendingSplash!.adLoadCallback.onAdLoaded(pendingSplash!);
    await finish(tester, flow);
    expect(attempts, ['int_spl_flow_hi1']);
    expect(shownUnits, ['int_spl_flow_hi1']);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('failed pending splash falls back to triggering placement only after completion', (tester) async {
    holdSplash = true;
    await mount(tester);
    await startSplashPreload(tester);
    final flow = ads.showCountedInterstitial(AdKey.interstitialCustomize);
    await tester.pump(const Duration(milliseconds: 100));
    expect(attempts, hasLength(1));
    holdSplash = false;
    successAt = 4; // remaining splash hi2/all fail, then custom hi1 succeeds
    pendingSplash!.adLoadCallback.onAdFailedToLoad(LoadAdError(3, 'test', 'no fill', null));
    await pendingSplash!.dispose();
    await finish(tester, flow);
    expect(attempts, ['int_spl_flow_hi1', 'int_spl_flow_hi2', 'int_spl_flow_all', 'int_custom_hi1']);
    expect(shownUnits, ['int_custom_hi1']);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('disabled destination leaves cached interstitial available', (tester) async {
    successAt = 1;
    await mount(tester);
    await startSplashPreload(tester);
    ads.disabled.add(AdKey.interstitialCustomize);
    await ads.showCountedInterstitial(AdKey.interstitialCustomize);
    expect(shown, 0);
    await finish(tester, ads.showCountedInterstitial(AdKey.interstitialIsland));
    expect(attempts, ['int_spl_flow_hi1']);
    expect(shown, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('destination disabled during preload wait does not consume cache', (tester) async {
    holdSplash = true;
    await mount(tester);
    await startSplashPreload(tester);
    final flow = ads.showCountedInterstitial(AdKey.interstitialCustomize);
    await tester.pump(const Duration(milliseconds: 100));
    ads.disabled.add(AdKey.interstitialCustomize);
    pendingSplash!.adLoadCallback.onAdLoaded(pendingSplash!);
    await finish(tester, flow);
    expect(shown, 0);
    await finish(tester, ads.showCountedInterstitial(AdKey.interstitialIsland));
    expect(attempts, ['int_spl_flow_hi1']);
    expect(shown, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('config invalidation drops old cached interstitial before next trigger', (tester) async {
    successAt = 1;
    await mount(tester);
    await startSplashPreload(tester);
    await RemoteConfigService.initialize(
      loadJson: () async => jsonEncode({
        'initialFlowAds': {'int_spl_flow': false, 'int_custom': true},
      }),
    );
    successAt = 2;
    await finish(tester, ads.showCountedInterstitial(AdKey.interstitialCustomize));
    expect(attempts, ['int_spl_flow_hi1', 'int_custom_hi1']);
    expect(shownUnits, ['int_custom_hi1']);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  tearDown(() {
    Get.delete<AdService>(force: true);
    Get.reset();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      instanceManager.channel,
      null,
    );
  });

  for (final key in [AdKey.interstitialHome, AdKey.rewardedUnlock, AdKey.appOpen]) {
    for (final succeeds in [false, true]) {
      testWidgets('${key.key} tries 1 then 2 then 3, success=$succeeds', (tester) async {
        successAt = succeeds ? 3 : -1;
        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(360, 800),
            builder: (_, _) => const GetMaterialApp(home: Scaffold(body: Text('Home'))),
          ),
        );
        final Future<dynamic> flow = switch (key) {
          AdKey.rewardedUnlock => ads.showRewarded(),
          AdKey.appOpen => ads.showAppOpenOnReturn(),
          _ => ads.showCountedInterstitial(key),
        };
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        await flow;
        expect(attempts.take(3), ['${key.key}_hi1', '${key.key}_hi2', '${key.key}_all']);
        expect(shown, succeeds ? 1 : 0);
        // An exhausted chain must not restart repeatedly inside the same loading screen.
        expect(attempts.length, 3); // Bundled rew_free preload is disabled.
        expect(ads.showingFullScreen, isFalse);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
