import 'dart:convert';

import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> load(Map<String, dynamic> config) =>
      RemoteConfigService.initialize(loadJson: () async => jsonEncode(config));

  setUp(() => load({}));

  test('bundled config: every placement on, initial flow and Unlock native preloads enabled', () async {
    await RemoteConfigService.initialize();
    for (final k in AdKey.values) {
      expect(RemoteConfigService.shouldShowAdForKey(k.key), isTrue, reason: k.key);
    }
    const preloaded = {
      'nat_unlock',
      'nat_lang_en',
      'nat_lang_en_sel',
      'int_spl_flow',
      'nat_lang',
      'nat_lang_sel',
      'nat_ob1',
      'nat_ob2',
      'nat_ob_full',
      'nat_ob3',
      'nat_home',
    };
    for (final k in AdKey.values) {
      expect(RemoteConfigService.shouldPreloadAdForKey(k.key), preloaded.contains(k.key), reason: k.key);
    }
    expect(RemoteConfigService.getInterstitialWaitSeconds(), 11);
    final bundled = jsonDecode(await rootBundle.loadString(RemoteConfigService.localAssetPath)) as Map;
    expect(RemoteConfigService.backgroundsNativeRowInterval, bundled['initialFlowAds']['nat_bg_count']);
    expect(RemoteConfigService.getAdsFlowCountForKey('int_battery'), 2);
    expect(RemoteConfigService.getAppOpenAwaySeconds(), 0);
    expect(RemoteConfigService.getAppOpenGapSeconds(), 0);
  });

  test('Home repeated-native controls default safely and stay independent of the main placement', () async {
    expect(RemoteConfigService.homeRepeatedNativesEnabled, isTrue);
    expect(RemoteConfigService.homeNativeRowInterval, 6);
    await load({
      'initialFlowAds': {'nat_home': true, 'nat_home_repeat': false, 'nat_home_row_count': 4},
    });
    expect(RemoteConfigService.homeRepeatedNativesEnabled, isFalse);
    expect(RemoteConfigService.shouldShowAdForKey('nat_home'), isTrue);
    expect(RemoteConfigService.homeNativeRowInterval, 4);
    await load({
      'initialFlowAds': {'nat_home_row_count': 0},
    });
    expect(RemoteConfigService.homeNativeRowInterval, 6);
  });

  test('reloadOnScrollHome defaults on and can be switched off', () async {
    expect(RemoteConfigService.homeReloadOnScroll, isTrue);
    await load({
      'initialFlowAds': {'nat_home': true, 'reloadOnScrollHome': false},
    });
    expect(RemoteConfigService.homeReloadOnScroll, isFalse);
    await load({
      'initialFlowAds': {'reloadOnScrollHome': true},
    });
    expect(RemoteConfigService.homeReloadOnScroll, isTrue);
  });

  test('Backgrounds native interval defaults to three and reads configured count', () async {
    expect(RemoteConfigService.backgroundsNativeRowInterval, 3);
    await load({
      'initialFlowAds': {'nat_bg_count': 5},
    });
    expect(RemoteConfigService.backgroundsNativeRowInterval, 5);
    await load({
      'initialFlowAds': {'nat_bg_count': 0},
    });
    expect(RemoteConfigService.backgroundsNativeRowInterval, 3);
  });

  test('ad keys are unique and at most 15 characters', () {
    final keys = AdKey.values.map((k) => k.key).toList();
    expect(keys.toSet().length, keys.length);
    for (final k in keys) {
      expect(k.length, lessThanOrEqualTo(15), reason: k);
    }
  });

  test('splash interstitial wait defaults to 10 s', () async {
    await load({});
    expect(RemoteConfigService.getInterstitialWaitSeconds(), 10);
    await load({
      'initialFlowAds': {'int_spl_wait': 4},
    });
    expect(RemoteConfigService.getInterstitialWaitSeconds(), 4);
  });

  test('Meowdoku sections remain independent and only literal true enables ads', () async {
    await load({
      'initialFlowAds': {'nat_example': true, 'int_example': 'true', 'int_example_count': '3'},
      'preloadAds': {'int_example': true},
      'googleAdsPriority': {
        'nat_example': [3, '2', 3, 0, -1, 'invalid', 1],
      },
    });
    expect(RemoteConfigService.shouldShowAdForKey('nat_example'), isTrue);
    expect(RemoteConfigService.shouldShowAdForKey('int_example'), isFalse);
    expect(RemoteConfigService.shouldPreloadAdForKey('nat_example'), isFalse);
    expect(RemoteConfigService.shouldPreloadAdForKey('int_example'), isTrue);
    expect(RemoteConfigService.getAdsFlowCountForKey('int_example'), 3);
    expect(RemoteConfigService.getGoogleAdsPriorityForKey('nat_example'), [3, 2, 1]);
    expect(RemoteConfigService.getGoogleAdsPriorityForKey('missing'), [1, 2, 3]);
  });

  test('priority preserves exact tier selections from config', () async {
    for (final priority in [
      [3],
      [3, 2],
      [1, 2, 3],
    ]) {
      await load({
        'googleAdsPriority': {'nat_home': priority},
      });
      expect(RemoteConfigService.getGoogleAdsPriorityForKey('nat_home'), priority);
    }
  });

  test('malformed and unavailable sources retain last valid config', () async {
    await load({
      'initialFlowAds': {'nat_example': true},
    });
    for (final invalid in ['{', '[]', '{"initialFlowAds":false}']) {
      await RemoteConfigService.initialize(loadJson: () async => invalid);
      expect(RemoteConfigService.shouldShowAdForKey('nat_example'), isTrue);
    }
    await RemoteConfigService.initialize(loadJson: () async => throw Exception('offline'));
    expect(RemoteConfigService.shouldShowAdForKey('nat_example'), isTrue);
  });

  test('missing and invalid numeric values use safe defaults', () async {
    await load({
      'initialFlowAds': {'int_example_count': 0},
      'googleAdsPriority': {'int_example': []},
    });
    expect(RemoteConfigService.getAdsFlowCountForKey('int_example'), 1);
    expect(RemoteConfigService.getGoogleAdsPriorityForKey('int_example'), [1, 2, 3]);
    expect(() => RemoteConfigService.getAdsFlowConfig()['nat_example'] = true, throwsUnsupportedError);
  });
}
