import 'dart:async';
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
  for (final failWhileAway in [false, true]) {
    testWidgets('Home repeated native wakes failed slot lazily on tab return (failed away=$failWhileAway)', (
      tester,
    ) async {
      Get.testMode = true;
      await RemoteConfigService.initialize(loadJson: () async => '{}');
      final ads = Get.put<AdService>(_Ads()) as _Ads;
      ads.ready.value = true;
      final selected = 0.obs;
      final oldInterval = VisibilityDetectorController.instance.updateInterval;
      VisibilityDetectorController.instance.updateInterval = const Duration(days: 1); // Drive visibility explicitly.
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        for (final pending in ads.requests) {
          if (!pending.isCompleted) pending.complete(null);
        }
        await tester.pump();
        VisibilityDetectorController.instance.notifyNow();
        VisibilityDetectorController.instance.updateInterval = oldInterval;
        Get.reset();
      });
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 800),
          builder: (_, _) => MaterialApp(
            home: Scaffold(
              body: NativeAdCard(
                placement: AdKey.nativeHome,
                refreshOnTab: (selected, 0),
                lazyTabRefresh: true,
                loadOnce: true,
                cacheNextOnLeave: false,
              ),
            ),
          ),
        ),
      );
      void visibility(bool visible) =>
          tester.widget<VisibilityDetector>(find.byType(VisibilityDetector)).onVisibilityChanged!(
            VisibilityInfo(
              key: ValueKey(visible),
              size: visible ? const Size(360, 190) : Size.zero,
              visibleBounds: visible ? const Rect.fromLTWH(0, 0, 360, 190) : Rect.zero,
            ),
          );
      visibility(true);
      await tester.pump();
      expect(ads.requests, hasLength(1));
      if (failWhileAway) selected.value = 1;
      ads.requests.first.complete(null);
      await tester.pump();
      visibility(false);
      if (!failWhileAway) selected.value = 1;
      expect(ads.requests, hasLength(1));
      selected.value = 0;
      await tester.pump();
      expect(find.byType(NativeAdShimmer), findsOneWidget);
      expect(ads.requests, hasLength(1), reason: 'An off-screen failed slot must not request on return');
      visibility(true);
      await tester.pump();
      expect(ads.requests, hasLength(2), reason: 'Restored slot retries when reached in the new Home visit');
      selected.value = 1;
      selected.value = 0;
      visibility(false);
      visibility(true);
      await tester.pump();
      expect(ads.requests, hasLength(2), reason: 'Pending retry survives rapid tab/scroll changes');
      ads.requests.last.complete(null);
      await tester.pump();
      visibility(false);
      selected.value = 1;
      selected.value = 0;
      await tester.pump();
      expect(ads.requests, hasLength(2));
      visibility(true);
      await tester.pump();
      expect(ads.requests, hasLength(3), reason: 'Failure is retryable again on later visits');
      ads.requests.last.complete(null);
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      VisibilityDetectorController.instance.notifyNow();
    });
  }
  final placements = [AdKey.nativeHome, AdKey.nativeCustomize, AdKey.nativeSetting];
  for (var index = 0; index < placements.length; index++) {
    final tabIndex = index;
    final placement = placements[index];
    for (final failWhileAway in [false, true]) {
      testWidgets('${placement.key} retries collapsed failure on tab return (failed away=$failWhileAway)', (
        tester,
      ) async {
        Get.testMode = true;
        await RemoteConfigService.initialize(loadJson: () async => '{}');
        final ads = Get.put<AdService>(_Ads()) as _Ads;
        ads.ready.value = true;
        final selected = tabIndex.obs;
        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(360, 800),
            builder: (_, _) => MaterialApp(
              home: Scaffold(
                body: NativeAdCard(placement: placement, refreshOnTab: (selected, tabIndex), cacheNextOnLeave: false),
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
        if (failWhileAway) {
          selected.value = (tabIndex + 1) % 3;
          selected.value = tabIndex;
          await tester.pump();
          expect(ads.requests, hasLength(1), reason: 'Returning while initial load is pending must not duplicate it');
          selected.value = (tabIndex + 1) % 3;
        }
        ads.requests.first.complete(null);
        await tester.pump();
        expect(tester.getSize(find.byType(NativeAdCard)).height, 0);
        if (!failWhileAway) selected.value = (tabIndex + 1) % 3;
        await tester.pump();
        expect(ads.requests, hasLength(1), reason: 'Leaving a failed tab must not request an ad');
        selected.value = tabIndex;
        await tester.pump();
        expect(ads.requests, hasLength(2));
        expect(find.byType(NativeAdShimmer), findsOneWidget);
        selected.value = (tabIndex + 1) % 3;
        selected.value = tabIndex;
        await tester.pump();
        expect(ads.requests, hasLength(2), reason: 'Rapid switches during retry must not duplicate the request');
        ads.requests.last.complete(null);
        await tester.pump();
        selected.value = (tabIndex + 1) % 3;
        selected.value = tabIndex;
        await tester.pump();
        expect(ads.requests, hasLength(3), reason: 'A later failure remains retryable on the next return');
        ads.requests.last.complete(null);
        await tester.pump();
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        VisibilityDetectorController.instance.notifyNow();
        Get.reset();
      });
    }
  }
}
