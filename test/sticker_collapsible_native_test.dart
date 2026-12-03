// Real AdWidget/Android view bridge, with no network requests or real impressions.
// ignore_for_file: implementation_imports
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:battery_customize/app/Widgets/native_ad_card.dart';
import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:google_mobile_ads/src/ad_instance_manager.dart';
import 'package:visibility_detector/visibility_detector.dart';

class _Ads extends AdService {
  late final pending = Completer<NativeAd?>();
  var loads = 0;
  var collapses = 0;
  bool collapseWorks = true;
  @override
  bool get isSupported => true;
  @override
  bool willShow(AdKey key) => true;
  @override
  Future<NativeAd?> loadNative(AdKey key) {
    loads++;
    return pending.future;
  }

  @override
  Future<bool> collapseNative(NativeAd ad) async {
    collapses++;
    return collapseWorks;
  }
}

void main() {
  for (final bridgeWorks in [true, false]) {
    testWidgets('Sticker native loads compact, expands, and collapses same ad (bridge=$bridgeWorks)', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      Get.testMode = true;
      await RemoteConfigService.initialize(loadJson: () async => '{}');
      final ads = Get.put<AdService>(_Ads()) as _Ads;
      ads.ready.value = true;
      ads.collapseWorks = bridgeWorks;
      var nativeViews = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        instanceManager.channel,
        (_) async => null,
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform_views,
        (call) async {
          final args = call.arguments is Map ? call.arguments as Map : {};
          if (call.method == 'resize') return {'width': args['width'], 'height': args['height']};
          if (call.method == 'create') {
            nativeViews++;
            return args['hybrid'] == true ? null : args['id'];
          }
          return null;
        },
      );
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 800),
          builder: (_, _) => const MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 360,
                  child: RepaintBoundary(
                    key: ValueKey('sticker_preview'),
                    child: NativeAdCard(placement: AdKey.nativeStickerExpanded),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      tester.widget<VisibilityDetector>(find.byType(VisibilityDetector)).onVisibilityChanged!(
        VisibilityInfo(
          key: const ValueKey('visible'),
          size: const Size(360, 88),
          visibleBounds: const Rect.fromLTWH(0, 0, 360, 88),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.getSize(find.byType(NativeAdCard)).height, 88);
      expect(find.byType(NativeAdShimmer), findsOneWidget);
      if (bridgeWorks && const bool.fromEnvironment('CAPTURE_COMPACT_AD')) {
        final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('sticker_preview')));
        await tester.runAsync(() async {
          final shot = await boundary.toImage(pixelRatio: 2);
          final bytes = await shot.toByteData(format: ui.ImageByteFormat.png);
          await Directory('tools/verification').create(recursive: true);
          await File('tools/verification/sticker-ad-shimmer-2026-11-27.png').writeAsBytes(bytes!.buffer.asUint8List());
          shot.dispose();
        });
      }
      final ad = NativeAd(
        adUnitId: 'test-sticker',
        factoryId: 'adCollapsible',
        listener: NativeAdListener(),
        request: const AdRequest(),
      );
      await ad.load();
      ads.pending.complete(ad);
      await tester.pump();
      await tester.pump();
      expect(tester.getSize(find.byType(NativeAdCard)).height, 288);
      expect(nativeViews, 1);
      expect(find.byKey(const ValueKey('collapse_native_ad')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('collapse_native_ad')));
      await tester.pump();
      await tester.pump();
      expect(tester.getSize(find.byType(NativeAdCard)).height, bridgeWorks ? 88 : 288);
      expect(ads.collapses, 1);
      expect(ads.loads, 1);
      expect(nativeViews, 1, reason: 'Collapse retains the same SDK ad/view instead of loading another ad');
      expect(tester.widget<AdWidget>(find.byType(AdWidget)).ad, same(ad));
      expect(tester.takeException(), isNull);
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
