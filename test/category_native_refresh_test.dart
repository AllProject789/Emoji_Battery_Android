// SDK platform-view bridge without real requests or impressions.
// ignore_for_file: implementation_imports
import 'dart:async';
import 'package:battery_customize/app/Widgets/native_ad_card.dart';
import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:google_mobile_ads/src/ad_instance_manager.dart';
import 'package:visibility_detector/visibility_detector.dart';

class _Ads extends AdService {
  final requests = <Completer<NativeAd?>>[];
  @override
  bool get isSupported => true;
  @override
  bool willShow(AdKey key) => true;
  @override
  Future<NativeAd?> loadNative(AdKey key) {
    final request = Completer<NativeAd?>();
    requests.add(request);
    return request.future;
  }
}

void main() {
  for (final placement in [AdKey.nativeViewMore, AdKey.nativeStickerLib, AdKey.nativeStatusBar, AdKey.nativeEditor]) {
    for (final count in [2, 3]) {
      testWidgets('${placement.key} refresh count $count respects shown time, loading and failure', (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        Get.testMode = true;
        await RemoteConfigService.initialize(
          loadJson: () async => '{"initialFlowAds":{"${placement.key}_count":$count}}',
        );
        final ads = Get.put<AdService>(_Ads()) as _Ads;
        ads.ready.value = true;
        final selection = 'trending'.obs;
        var category = 0;
        void change(int times) {
          for (var i = 0; i < times; i++) {
            selection.value = 'category_${category++}';
          }
        }

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          instanceManager.channel,
          (_) async => null,
        );
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform_views,
          (call) async {
            final args = call.arguments is Map ? call.arguments as Map : {};
            if (call.method == 'resize') return {'width': args['width'], 'height': args['height']};
            if (call.method == 'create') return args['hybrid'] == true ? null : args['id'];
            return null;
          },
        );
        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(360, 800),
            builder: (_, _) => MaterialApp(
              home: Scaffold(
                body: NativeAdCard(placement: placement, refreshOnSelection: selection, cacheNextOnLeave: false),
              ),
            ),
          ),
        );
        await tester.pump();
        tester.widget<VisibilityDetector>(find.byType(VisibilityDetector)).onVisibilityChanged!(
          VisibilityInfo(
            key: const ValueKey('visible'),
            size: const Size(360, 190),
            visibleBounds: const Rect.fromLTWH(0, 0, 360, 190),
          ),
        );
        await tester.pump();
        expect(ads.requests, hasLength(1));
        change(10);
        await tester.pump(const Duration(seconds: 4));
        expect(ads.requests, hasLength(1), reason: 'Ignore category changes during initial loading');
        final ad = NativeAd(
          adUnitId: 'fake',
          factoryId: 'adMedia',
          request: const AdRequest(),
          listener: NativeAdListener(),
        );
        await ad.load();
        ads.requests.first.complete(ad);
        await tester.pump();
        await tester.pump();
        change(count - 1);
        await tester.pump();
        expect(ads.requests, hasLength(1));
        change(1);
        await tester.pump(const Duration(milliseconds: 2999));
        expect(ads.requests, hasLength(1), reason: 'Wait three seconds after showing, not after request start');
        change(10);
        await tester.pump(const Duration(milliseconds: 1));
        expect(ads.requests, hasLength(2), reason: 'Only one queued refresh');
        change(10);
        await tester.pump(const Duration(seconds: 4));
        expect(ads.requests, hasLength(2), reason: 'No overlapping or queued loads during replacement request');
        ads.requests[1].complete(null);
        await tester.pump();
        void collapsed() => tester.widget<VisibilityDetector>(find.byType(VisibilityDetector)).onVisibilityChanged!(
          VisibilityInfo(key: const ValueKey('collapsed'), size: Size.zero, visibleBounds: Rect.zero),
        );
        collapsed(); // Real no-fill removes the slot's bounds; the previous test never simulated this.
        change(count - 1);
        await tester.pump();
        expect(ads.requests, hasLength(2));
        change(1);
        await tester.pump();
        expect(ads.requests, hasLength(3), reason: 'Can retry after no-fill on next count');
        ads.requests.last.complete(null);
        await tester.pump();
        collapsed();
        change(count);
        await tester.pump();
        expect(ads.requests, hasLength(4), reason: 'Repeated no-fill can retry even after visibility becomes zero');
        change(10);
        await tester.pump(const Duration(seconds: 4));
        expect(ads.requests, hasLength(4), reason: 'Retry also ignores category changes while loading');
        final recovered = NativeAd(
          adUnitId: 'recovered',
          factoryId: 'adMedia',
          request: const AdRequest(),
          listener: NativeAdListener(),
        );
        await recovered.load();
        ads.requests.last.complete(recovered);
        await tester.pump();
        await tester.pump();
        change(count);
        await tester.pump(const Duration(milliseconds: 2999));
        expect(ads.requests, hasLength(4), reason: 'Recovered ad must also be displayed for at least three seconds');
        await tester.pump(const Duration(milliseconds: 1));
        expect(ads.requests, hasLength(5));
        ads.requests.last.complete(null);
        await tester.pump();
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
}
