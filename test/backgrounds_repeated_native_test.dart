import 'dart:async';
import 'dart:convert';

import 'package:battery_customize/app/Widgets/native_ad_card.dart';
import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/mock_catalog.dart';
import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:battery_customize/app/modules/backgrounds/backgrounds_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:visibility_detector/visibility_detector.dart';

class _Ads extends AdService {
  int refills = 0;
  int loads = 0;
  final pending = Completer<NativeAd?>();
  @override
  bool get isSupported => true;
  @override
  bool willShow(AdKey key) => RemoteConfigService.shouldShowAdForKey(key.key);
  @override
  Future<void> refillNative(AdKey key) async {
    refills++;
  }

  @override
  Future<NativeAd?> loadNative(AdKey key) {
    loads++;
    return pending.future;
  }
}

void main() {
  testWidgets('Backgrounds interval updates live, forward-only warm-up, no upward repeat loads', (tester) async {
    Get.testMode = true;
    Future<void> config(int count) => RemoteConfigService.initialize(
      loadJson: () async => jsonEncode({
        'initialFlowAds': {'nat_bg': true, 'nat_bg_count': count},
      }),
    );
    await config(3);
    final ads = Get.put<AdService>(_Ads()) as _Ads;
    ads.ready.value = true;
    final oldInterval = VisibilityDetectorController.instance.updateInterval;
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      if (!ads.pending.isCompleted) ads.pending.complete(null);
      await tester.pump();
      VisibilityDetectorController.instance.updateInterval = oldInterval;
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      Get.reset();
    });
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => const GetMaterialApp(home: BackgroundsView()),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    final list = tester.widget<ListView>(find.byType(ListView));
    final delegate = list.childrenDelegate as SliverChildBuilderDelegate;
    expect(delegate.childCount, MockCatalog.backgrounds.length + MockCatalog.backgrounds.length ~/ 3);
    expect(
      tester.getRect(find.byKey(const ValueKey('background_native_after_3'))).top,
      greaterThanOrEqualTo(tester.getRect(find.byKey(ValueKey(MockCatalog.backgrounds[2].id))).bottom),
    );
    final cards = tester.widgetList<NativeAdCard>(find.byType(NativeAdCard));
    expect(
      cards.every((card) => card.loadOnce && !card.cacheNextOnLeave && card.placement == AdKey.nativeBackgrounds),
      isTrue,
    );
    expect(ads.refills, 0);
    void scroll({double delta = 20, bool start = true, bool user = true, AxisDirection axis = AxisDirection.down}) {
      final context = tester.element(find.byType(ListView));
      final metrics = FixedScrollMetrics(
        minScrollExtent: 0,
        maxScrollExtent: 5000,
        pixels: 100,
        viewportDimension: 700,
        axisDirection: axis,
        devicePixelRatio: 1,
      );
      if (start) {
        ScrollStartNotification(
          metrics: metrics,
          context: context,
          dragDetails: user ? DragStartDetails() : null,
        ).dispatch(context);
      }
      ScrollUpdateNotification(
        metrics: metrics,
        context: context,
        scrollDelta: delta,
        dragDetails: user ? DragUpdateDetails(globalPosition: Offset.zero) : null,
      ).dispatch(context);
    }

    scroll(delta: -20);
    scroll(user: false);
    scroll(axis: AxisDirection.right);
    expect(ads.refills, 0);
    scroll();
    scroll(start: false);
    expect(ads.refills, 1);
    scroll(delta: -20);
    expect(ads.refills, 1);
    scroll();
    expect(ads.refills, 2); // Service coalesces these warm-ups while cached/pending.
    final controller = tester.state<ScrollableState>(find.byType(Scrollable)).position;
    controller.jumpTo(1200);
    await tester.pump(const Duration(seconds: 2));
    controller.jumpTo(0);
    await tester.pump(const Duration(seconds: 2));
    ads.pending.complete(null);
    await tester.pump();
    controller.jumpTo(1200);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    final before = ads.loads;
    controller.jumpTo(0);
    await tester.pump(const Duration(seconds: 2));
    expect(ads.loads, before, reason: 'Visited slots remain alive and do not retry on upward scrolling');
    await config(4);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(
      (tester.widget<ListView>(find.byType(ListView)).childrenDelegate as SliverChildBuilderDelegate).childCount,
      45,
    );
    expect(tester.takeException(), isNull);
  });
}
