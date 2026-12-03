// Mock the SDK bridge; no network requests or real impressions.
// ignore_for_file: implementation_imports
import 'dart:async';
import 'dart:convert';

import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:battery_customize/app/data/services/ad_waterfall.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:battery_customize/app/modules/home/controllers/home_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:google_mobile_ads/src/ad_instance_manager.dart';

class _Ads extends AdService {
  bool exitEnabled = true;
  @override
  bool get isSupported => true;
  @override
  bool allowed(AdKey key) => true;
  @override
  bool willShow(AdKey key) => key != AdKey.nativeExit || exitEnabled;
  @override
  List<String> unitIdsFor(AdKey key) => orderAdUnitIds([
    '${key.key}_hi1',
    '${key.key}_hi2',
    '${key.key}_all',
  ], RemoteConfigService.getGoogleAdsPriorityForKey(key.key));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Ads ads;
  final attempts = <String>[];
  final requested = <Ad>[];
  var successAt = 3;

  setUp(() async {
    final config = jsonDecode(await rootBundle.loadString(RemoteConfigService.localAssetPath)) as Map<String, dynamic>;
    // Waterfall scenarios explicitly exercise all tiers independently of the live bundled priority.
    config['googleAdsPriority'] = {
      for (final key in AdKey.values) key.key: [1, 2, 3],
    };
    await RemoteConfigService.initialize(loadJson: () async => jsonEncode(config));
    ads = _Ads()..ready.value = true;
    attempts.clear();
    requested.clear();
    successAt = 3;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      instanceManager.channel,
      (call) async {
        if (call.method != 'loadNativeAd' && call.method != 'loadBannerAd') return null;
        final args = call.arguments as Map;
        attempts.add(args['adUnitId'] as String);
        final ad = instanceManager.adFor(args['adId'] as int)!;
        requested.add(ad);
        final listener = ad is NativeAd ? ad.listener : (ad as BannerAd).listener;
        scheduleMicrotask(() {
          if (attempts.length == successAt) {
            listener.onAdLoaded!(ad);
          } else {
            listener.onAdFailedToLoad!(ad, LoadAdError(3, 'test', 'no fill', null));
          }
        });
        return null;
      },
    );
  });

  tearDown(() async {
    for (final ad in requested) {
      await ad.dispose();
    }
    ads.onClose();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      instanceManager.channel,
      null,
    );
  });

  for (final native in [true, false]) {
    for (final success in [2, 3, -1]) {
      test('${native ? 'native' : 'banner'} SDK loader advances through failures (success=$success)', () async {
        successAt = success;
        final key = native ? AdKey.nativeObFull : AdKey.bannerNotch;
        final ad = native ? await ads.loadNative(key) : await ads.loadBanner(key);
        expect(attempts, ['${key.key}_hi1', '${key.key}_hi2', '${key.key}_all'].take(success < 0 ? 3 : success));
        expect(ad?.adUnitId, success < 0 ? null : attempts.last);
      });
    }
  }

  for (final native in [true, false]) {
    for (final priority in [
      [3],
      [3, 2],
      [1, 2, 3],
    ]) {
      for (final success in {1, priority.length, -1}) {
        test('${native ? 'native' : 'banner'} requests exactly $priority (success=$success)', () async {
          final key = native ? AdKey.nativeObFull : AdKey.bannerNotch;
          await RemoteConfigService.initialize(
            loadJson: () async => jsonEncode({
              'googleAdsPriority': {key.key: priority},
            }),
          );
          successAt = success;
          final ad = native ? await ads.loadNative(key) : await ads.loadBanner(key);
          final expected = priority.map((tier) => '${key.key}_${tier == 3 ? 'all' : 'hi$tier'}');
          expect(attempts, success < 0 ? expected : expected.take(success));
          expect(ad == null, success < 0);
        });
      }
    }
  }

  test('exhausted native preload releases loading state and can retry on display', () async {
    successAt = -1;
    await ads.preloadNative(AdKey.nativeObFull);
    expect(ads.takeNative(AdKey.nativeObFull), isNull);
    expect(attempts, hasLength(3));
    attempts.clear();
    successAt = 2;
    final ad = await ads.loadNative(AdKey.nativeObFull);
    expect(attempts, ['nat_ob_full_hi1', 'nat_ob_full_hi2']);
    expect(ad?.adUnitId, 'nat_ob_full_hi2');
  });

  for (final enabled in [true, false]) {
    test('Home initializes Unlock native preload only when config enables it ($enabled)', () async {
      await RemoteConfigService.initialize(
        loadJson: () async => jsonEncode({
          'preloadAds': {'nat_unlock': enabled},
          'googleAdsPriority': {
            'nat_unlock': [3],
          },
        }),
      );
      successAt = 1;
      Get.put<AdService>(ads);
      final home = HomeController();
      try {
        home.onInit();
        // Joins the Home-started request rather than issuing another load.
        await ads.preloadNative(AdKey.nativeUnlock);
        expect(attempts, enabled ? ['nat_unlock_all'] : isEmpty);
        if (enabled) {
          final ad = await ads.loadNative(AdKey.nativeUnlock);
          expect(ad?.adUnitId, 'nat_unlock_all');
          expect(attempts, ['nat_unlock_all']);
        }
      } finally {
        home.onClose();
        Get.delete<AdService>(force: true);
      }
    });
  }
  test('scroll cache retains one matching native until a visible slot consumes it', () async {
    successAt = 1;
    await ads.refillNative(AdKey.nativeHome);
    await ads.refillNative(AdKey.nativeHome);
    await ads.refillNative(AdKey.nativeCustomize);
    expect(attempts, hasLength(1), reason: 'Cached matching layouts suppress another preload');
    final shown = await ads.loadNative(AdKey.nativeHome);
    expect(shown, same(requested.first));
    expect(attempts, hasLength(1), reason: 'The visible slot consumes the cached ad without a new request');
    successAt = 2;
    await ads.refillNative(AdKey.nativeHome);
    expect(attempts, hasLength(2), reason: 'Next scroll can warm the now-empty cache');
  });

  test('pending Backgrounds scroll preload is shared with returning Status Bar without another request', () async {
    successAt = 1;
    final warm = ads.refillNative(AdKey.nativeBackgrounds);
    final duplicate = ads.refillNative(AdKey.nativeBackgrounds);
    final returning = ads.loadNative(AdKey.nativeStatusBar);
    await Future.wait([warm, duplicate]);
    expect(await returning, same(requested.single));
    expect(attempts, ['nat_bg_hi1']);
  });

  test('planned preloads of same-size placements each get their own ad (onboarding 1 → 2 → 3)', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      instanceManager.channel,
      (call) async {
        if (call.method != 'loadNativeAd') return null;
        final args = call.arguments as Map;
        attempts.add(args['adUnitId'] as String);
        final ad = instanceManager.adFor(args['adId'] as int)! as NativeAd;
        requested.add(ad);
        scheduleMicrotask(() => ad.listener.onAdLoaded!(ad));
        return null;
      },
    );
    // Language opening asks for pages 1 and 2 together; the onboarding controller asks again, then page 3 follows.
    await Future.wait([
      ads.preloadNative(AdKey.nativeOb1),
      ads.preloadNative(AdKey.nativeOb2),
      ads.preloadNative(AdKey.nativeOb3),
    ]);
    expect(attempts, hasLength(3), reason: 'Each planned page loads its own ad even though all three share one layout');
    await ads.preloadNative(AdKey.nativeOb2);
    expect(attempts, hasLength(3), reason: 'A placement that already has its ad is not requested again');
    final page1 = await ads.loadNative(AdKey.nativeOb1);
    final page2 = await ads.loadNative(AdKey.nativeOb2);
    final page3 = await ads.loadNative(AdKey.nativeOb3);
    expect(attempts, hasLength(3), reason: 'Every page shows from its preload — no load-and-show');
    expect([page1?.adUnitId, page2?.adUnitId, page3?.adUnitId], ['nat_ob1_hi1', 'nat_ob2_hi1', 'nat_ob3_hi1']);
  });

  for (final pair in [
    [AdKey.nativeHome, AdKey.nativeCustomize],
    [AdKey.nativeBackgrounds, AdKey.nativeStatusBar],
    [AdKey.nativeBackgrounds, AdKey.nativeEditor],
    [AdKey.nativePet, AdKey.nativeAnimation],
    [AdKey.nativeIcon, AdKey.nativeExit],
    [AdKey.nativeSplash, AdKey.nativeSplash],
    [AdKey.nativeOb1, AdKey.nativeOb1],
    [AdKey.nativeObFull, AdKey.nativeObFull],
    [AdKey.nativeStickerExpanded, AdKey.nativeStickerExpanded],
  ]) {
    test('${pair.first.nativeStyle.name} cache supplies ${pair.last.key} without a new SDK request', () async {
      successAt = 1;
      await ads.refillNative(pair.first);
      final cached = requested.single;
      expect(await ads.loadNative(pair.last), same(cached));
      expect(attempts, hasLength(1));
    });
  }

  test('Exit uses a cached Home layout without a new request', () async {
    successAt = 1;
    await ads.refillNative(AdKey.nativeHome);
    final cached = requested.single;
    final exit = ads.takeCachedNativeForExit();
    expect(exit?.ad, same(cached));
    expect(exit?.style, NativeStyle.media);
    expect(ads.takeCachedNativeForExit(), isNull);
    expect(attempts, hasLength(1));
  });

  test('Exit never requests or preloads, including when its remote preload flag is on', () async {
    await RemoteConfigService.initialize(
      loadJson: () async => '{"initialFlowAds":{"nat_exit":true},"preloadAds":{"nat_exit":true}}',
    );
    await ads.preloadNative(AdKey.nativeExit);
    await ads.refillNative(AdKey.nativeExit);
    expect(await ads.loadNative(AdKey.nativeExit), isNull);
    expect(ads.takeCachedNativeForExit(), isNull);
    expect(attempts, isEmpty);
  });

  test('Exit preserves reserved onboarding and fullscreen cached ads', () async {
    successAt = 1;
    await ads.preloadNative(AdKey.nativeOb1);
    successAt = 2;
    await ads.preloadNative(AdKey.nativeObFull);
    expect(ads.takeCachedNativeForExit(), isNull);
    expect(ads.takeNative(AdKey.nativeOb1), isNotNull);
    expect(ads.takeNative(AdKey.nativeObFull), isNotNull);
    expect(attempts, hasLength(2));
  });

  test('Exit gate keeps cached ads available for their ordinary screens', () async {
    successAt = 1;
    await ads.refillNative(AdKey.nativeHome);
    ads.exitEnabled = false;
    expect(ads.takeCachedNativeForExit(), isNull);
    expect(ads.takeNative(AdKey.nativeHome), same(requested.single));
  });

  test('cache never supplies a native with the wrong layout', () async {
    successAt = 1;
    await ads.refillNative(AdKey.nativeHome);
    final cached = requested.single;
    successAt = 2;
    final large = await ads.loadNative(AdKey.nativeIcon);
    expect(large, isNot(same(cached)));
    expect(attempts, hasLength(2));
    expect(await ads.loadNative(AdKey.nativeHome), same(cached));
    expect(attempts, hasLength(2));
  });

  for (final pair in [
    [AdKey.nativeLanguage, AdKey.nativeLanguagePicked],
    [AdKey.nativeLanguage, AdKey.nativeLanguageEnglish],
    [AdKey.nativeLanguageEnglish, AdKey.nativeLanguageEnglishPicked],
    [AdKey.nativeOb1, AdKey.nativeOb2],
    [AdKey.nativeOb2, AdKey.nativeOb3],
  ]) {
    test('${pair.first.key} cannot consume the next page preload when it loads first', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        instanceManager.channel,
        (call) async {
          if (call.method == 'loadNativeAd') {
            final args = call.arguments as Map;
            attempts.add(args['adUnitId'] as String);
            requested.add(instanceManager.adFor(args['adId'] as int)!);
          }
          return null;
        },
      );
      final firstPreload = ads.preloadNative(pair.first);
      final nextPreload = ads.preloadNative(pair.last);
      await Future<void>.delayed(Duration.zero);
      final first = requested.first as NativeAd;
      final next = requested.last as NativeAd;
      next.listener.onAdLoaded!(next);
      await nextPreload;
      expect(ads.takeNative(pair.first), isNull, reason: 'Do not steal the next page ad');
      final showingFirst = ads.loadNative(pair.first);
      await Future<void>.delayed(Duration.zero);
      expect(attempts, hasLength(2), reason: 'Join the first page own pending preload');
      first.listener.onAdLoaded!(first);
      await firstPreload;
      expect(await showingFirst, same(first));
      expect(await ads.loadNative(pair.last), same(next));
      expect(attempts, hasLength(2), reason: 'The next page still has its preload, with no new request');
    });
  }

  test('scroll preload and visible native join a single pending load', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      instanceManager.channel,
      (call) async {
        if (call.method == 'loadNativeAd') {
          final args = call.arguments as Map;
          attempts.add(args['adUnitId'] as String);
          requested.add(instanceManager.adFor(args['adId'] as int)!);
        }
        return null;
      },
    );
    final first = ads.refillNative(AdKey.nativeHome);
    final second = ads.refillNative(AdKey.nativeHome);
    final showing = ads.loadNative(AdKey.nativeHome);
    expect(second, same(first));
    await Future<void>.delayed(Duration.zero);
    expect(attempts, hasLength(1));
    final loaded = requested.single as NativeAd;
    loaded.listener.onAdLoaded!(loaded);
    await first;
    await second;
    expect(await showing, same(loaded));
    expect(attempts, hasLength(1));
  });
  test('scroll does not preload another ad while a visible native is requesting', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      instanceManager.channel,
      (call) async {
        if (call.method == 'loadNativeAd') {
          final args = call.arguments as Map;
          attempts.add(args['adUnitId'] as String);
          requested.add(instanceManager.adFor(args['adId'] as int)!);
        }
        return null;
      },
    );
    final showing = ads.loadNative(AdKey.nativeHome);
    await ads.refillNative(AdKey.nativeHome);
    await ads.refillNative(AdKey.nativeCustomize);
    await Future<void>.delayed(Duration.zero);
    expect(attempts, hasLength(1));
    final loaded = requested.single as NativeAd;
    loaded.listener.onAdLoaded!(loaded);
    expect(await showing, same(loaded));
    successAt = 2;
    final refill = ads.refillNative(AdKey.nativeHome);
    await Future<void>.delayed(Duration.zero);
    expect(attempts, hasLength(2), reason: 'After display load finishes, next scroll can warm the cache');
    final next = requested.last as NativeAd;
    next.listener.onAdLoaded!(next);
    await refill;
  });
}
