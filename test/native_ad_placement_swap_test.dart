// Exercise the real SDK widget/Android view bridge without network requests or impressions.
// ignore_for_file: implementation_imports
import 'package:battery_customize/app/Widgets/native_ad_card.dart';
import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:google_mobile_ads/src/ad_instance_manager.dart';
import 'package:visibility_detector/visibility_detector.dart';

class _Ads extends AdService {
  final cache = <AdKey, NativeAd>{};
  @override
  bool get isSupported => true;
  @override
  bool willShow(AdKey key) => true;
  @override
  NativeAd? takeNative(AdKey key) => cache.remove(key);
  @override
  Future<NativeAd?> loadNative(AdKey key) async => takeNative(key);
}

void main() {
  for (final keys in [
    [AdKey.nativeOb1, AdKey.nativeOb2, AdKey.nativeOb3],
    [AdKey.nativeLanguage, AdKey.nativeLanguagePicked],
  ]) {
    testWidgets('cached ${keys.first.key} mounts immediately and swaps use fresh Android views', (tester) async {
      Get.testMode = true;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await RemoteConfigService.initialize(loadJson: () async => '{}');
      final ads = Get.put<AdService>(_Ads()) as _Ads;
      ads.ready.value = true;
      final createdFor = <int>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        instanceManager.channel,
        (_) async => null,
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform_views,
        (call) async {
          if (call.method == 'resize') {
            final args = call.arguments as Map;
            return {'width': args['width'], 'height': args['height']};
          }
          if (call.method == 'create') {
            final args = call.arguments as Map;
            final params = args['params'] as Uint8List;
            createdFor.add(const StandardMessageCodec().decodeMessage(ByteData.sublistView(params)) as int);
            return args['hybrid'] == true ? null : args['id'];
          }
          return null;
        },
      );
      final ids = <int>[];
      for (final key in keys) {
        final ad = NativeAd(
          adUnitId: 'test-${key.key}',
          factoryId: key.nativeStyle.factoryId,
          listener: NativeAdListener(),
          request: const AdRequest(),
        );
        await ad.load();
        ids.add(instanceManager.adIdFor(ad)!);
        ads.cache[key] = ad;
      }
      for (var i = 0; i < keys.length; i++) {
        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(360, 800),
            builder: (_, _) => MaterialApp(
              home: Scaffold(body: NativeAdCard(placement: keys[i], instantSwap: true)),
            ),
          ),
        );
        expect(
          find.byType(NativeAdShimmer),
          findsNothing,
          reason: 'Ready cache must show on first frame, before visibility callbacks',
        );
        expect(tester.widget<AdWidget>(find.byType(AdWidget)).ad, same(instanceManager.adFor(ids[i])));
        if (i == 0) {
          tester.widget<VisibilityDetector>(find.byType(VisibilityDetector)).onVisibilityChanged!(
            VisibilityInfo(
              key: const ValueKey('visible'),
              size: const Size(360, 216),
              visibleBounds: const Rect.fromLTWH(0, 0, 360, 216),
            ),
          );
        }
        await tester.pump();
        await tester.pump();
        expect(
          createdFor,
          ids.take(i + 1).toList(),
          reason: 'Each page must attach its own native ad, not the disposed previous view',
        );
        expect(instanceManager.isWidgetAdIdMounted(ids[i]), isTrue);
        // A normal rebuild of the same ad must retain its view.
        await tester.pump();
        expect(createdFor, hasLength(i + 1));
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      VisibilityDetectorController.instance.notifyNow();
      Get.reset();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        instanceManager.channel,
        null,
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform_views,
        null,
      );
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
