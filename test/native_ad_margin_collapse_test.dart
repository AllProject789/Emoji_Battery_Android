import 'dart:async';
import 'dart:convert';
import 'package:battery_customize/app/Widgets/native_ad_card.dart';
import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:visibility_detector/visibility_detector.dart';

class _Ads extends AdService {
  final pending = Completer<NativeAd?>();
  bool supported = true;
  @override
  bool get isSupported => supported;
  @override
  bool willShow(AdKey key) => RemoteConfigService.shouldShowAdForKey(key.key);
  @override
  Future<NativeAd?> loadNative(AdKey key) => willShow(key) ? pending.future : Future.value(null);
}

void main() {
  final placements = AdKey.values
      .where(
        (k) =>
            k.name.startsWith('native') &&
            !{AdKey.nativeOb1, AdKey.nativeOb2, AdKey.nativeOb3, AdKey.nativeObFull, AdKey.nativeSplash}.contains(k),
      )
      .toList();
  for (final mode in ['failed', 'disabled', 'unsupported']) {
    testWidgets('All ordinary native placements collapse their owned margins when $mode', (tester) async {
      Get.testMode = true;
      await RemoteConfigService.initialize(
        loadJson: () async => jsonEncode({
          'initialFlowAds': {for (final key in placements) key.key: mode != 'disabled'},
        }),
      );
      final ads = Get.put<AdService>(_Ads()) as _Ads;
      ads.ready.value = true;
      ads.supported = mode != 'unsupported';
      final oldPlaceholder = NativeAdCard.showPlaceholders;
      NativeAdCard.showPlaceholders = false;
      final oldInterval = VisibilityDetectorController.instance.updateInterval;
      VisibilityDetectorController.instance.updateInterval = Duration.zero;
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        NativeAdCard.showPlaceholders = oldPlaceholder;
        VisibilityDetectorController.instance.updateInterval = oldInterval;
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        Get.delete<AdService>(force: true);
        Get.reset();
      });
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 800),
          builder: (_, _) => MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final key in placements)
                      NativeAdCard(
                        key: ValueKey(key),
                        placement: key,
                        cacheNextOnLeave: false,
                        margin: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      if (mode == 'failed') {
        for (final detector in tester.widgetList<VisibilityDetector>(find.byType(VisibilityDetector)).toList()) {
          detector.onVisibilityChanged!(
            VisibilityInfo(
              key: detector.key!,
              size: const Size(360, 200),
              visibleBounds: const Rect.fromLTWH(0, 0, 360, 200),
            ),
          );
        }
        await tester.pump();
        for (final key in placements) {
          expect(tester.getSize(find.byKey(ValueKey(key))).height, key.nativeStyle.loadingHeight + 30, reason: key.key);
        }
        ads.pending.complete(null);
        await tester.pump();
        await tester.pump();
      }
      for (final key in placements) {
        expect(tester.getSize(find.byKey(ValueKey(key))).height, 0, reason: '${key.key} leaves no ad margins');
      }
      await tester.pumpWidget(const SizedBox.shrink());
      if (!ads.pending.isCompleted) ads.pending.complete(null);
      await tester.pump();
      VisibilityDetectorController.instance.notifyNow();
    });
  }
}
