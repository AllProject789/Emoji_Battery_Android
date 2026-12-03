// ignore_for_file: implementation_imports
import 'dart:convert';

import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:battery_customize/app/data/services/ad_waterfall.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:google_mobile_ads/src/ad_instance_manager.dart';

class _Ads extends AdService {
  @override
  bool get canShow => true;
  @override
  bool willShow(AdKey key) => RemoteConfigService.shouldShowAdForKey(key.key);
  @override
  List<String> unitIdsFor(AdKey key) =>
      orderAdUnitIds(['hi1-id', 'hi2-id', 'all-id'], RemoteConfigService.getGoogleAdsPriorityForKey(key.key));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Ads ads;
  final requested = <NativeAd>[];
  final disposed = <int>[];

  Future<void> config({bool enabled = true, bool preload = false, List<int> priority = const [1, 2, 3]}) =>
      RemoteConfigService.initialize(
        loadJson: () async => jsonEncode({
          'initialFlowAds': {'nat_ob_full': enabled},
          'preloadAds': {'nat_ob_full': preload},
          'googleAdsPriority': {'nat_ob_full': priority},
        }),
      );

  Future<void> flush() => Future<void>.delayed(Duration.zero);

  setUp(() async {
    Get.testMode = true;
    await config();
    ads = _Ads()..ready.value = true;
    Get.put<AdService>(ads);
    requested.clear();
    disposed.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      instanceManager.channel,
      (call) async {
        final args = call.arguments as Map?;
        if (call.method == 'loadNativeAd') requested.add(instanceManager.adFor(args!['adId'] as int)! as NativeAd);
        if (call.method == 'disposeAd') disposed.add(args!['adId'] as int);
        return null;
      },
    );
  });
  tearDown(() async {
    Get.delete<AdService>(force: true);
    Get.reset();
    await flush();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      instanceManager.channel,
      null,
    );
  });

  test('disabling a placement cancels its pending request and disposes a late success', () async {
    final loading = ads.loadNative(AdKey.nativeObFull);
    await flush();
    final pending = requested.single;
    final id = instanceManager.adIdFor(pending)!;
    await config(enabled: false);
    expect(await loading, isNull);
    pending.listener.onAdLoaded!(pending);
    await flush();
    expect(disposed, contains(id));
    expect(requested, hasLength(1));
  });

  test('priority update cancels old load and the next request uses new first ID', () async {
    final old = ads.loadNative(AdKey.nativeObFull);
    await flush();
    await config(priority: [3, 2, 1]);
    expect(await old, isNull);
    final updated = ads.loadNative(AdKey.nativeObFull);
    await flush();
    expect(requested.last.adUnitId, 'all-id');
    requested.last.listener.onAdLoaded!(requested.last);
    final ad = await updated;
    expect(ad?.adUnitId, 'all-id');
    await ad?.dispose();
  });

  test('config update discards cached native instead of serving the old configuration', () async {
    await config(preload: true);
    await flush();
    final cached = requested.single;
    final id = instanceManager.adIdFor(cached)!;
    cached.listener.onAdLoaded!(cached);
    await flush();
    await config(enabled: false);
    await flush();
    expect(ads.takeNative(AdKey.nativeObFull), isNull);
    expect(disposed, contains(id));
  });
}
