import 'dart:async';
import 'dart:convert';
import 'package:battery_customize/app/Widgets/native_ad_card.dart';
import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/mock_catalog.dart';
import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:battery_customize/app/data/services/app_state_service.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/modules/home/controllers/home_controller.dart';
import 'package:battery_customize/app/modules/home/views/home_view.dart';
import 'package:battery_customize/app/modules/main/controllers/main_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

class _Ads extends AdService {
  final requests = <Completer<NativeAd?>>[];
  int refills = 0;
  @override
  Future<void> refillNative(AdKey key) async {
    refills++;
  }

  @override
  bool get isSupported => true;
  @override
  bool willShow(AdKey key) => true;
  @override
  Future<NativeAd?> loadNative(AdKey key) {
    final pending = Completer<NativeAd?>();
    requests.add(pending);
    return pending.future;
  }
}

void main() {
  for (final interval in [2, 6]) {
    testWidgets('Home repeats every $interval rows, visible only, and switches back to one live', (tester) async {
      Get.reset();
      Get.testMode = true;
      SharedPreferences.setMockInitialValues({});
      await StorageService.init();
      Future<void> config(bool repeat, int rows) => RemoteConfigService.initialize(
        loadJson: () async => jsonEncode({
          'initialFlowAds': {'nat_home_repeat': repeat, 'nat_home_row_count': rows},
        }),
      );
      await config(true, interval);
      Get.put(AppStateService());
      final shell = Get.put(MainShellController());
      Get.put(HomeController());
      final ads = Get.put<AdService>(_Ads()) as _Ads;
      ads.ready.value = true;
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        for (final pending in ads.requests) {
          if (!pending.isCompleted) pending.complete(null);
        }
        await tester.pump();
        VisibilityDetectorController.instance.notifyNow();
        Get.reset();
      });
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 800),
          builder: (_, _) => const GetMaterialApp(home: Scaffold(body: HomeView())),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 1));
      VisibilityDetectorController.instance.notifyNow();
      await tester.pump();
      final remaining = MockCatalog.categories.where((c) => c.id != 'trending').toList();
      final cards = tester.widgetList<NativeAdCard>(find.byType(NativeAdCard)).toList();
      expect(cards, hasLength(1 + remaining.length ~/ interval));
      for (var i = 0; i < remaining.length; i++) {
        expect(
          find.byKey(ValueKey('home_native_after_${remaining[i].id}')),
          (i + 1) % interval == 0 ? findsOneWidget : findsNothing,
        );
      }
      for (final card in cards.skip(1)) {
        expect(card.margin, cards.first.margin);
        expect(card.placement, AdKey.nativeHome);
        expect(card.cacheNextOnLeave, isFalse);
        expect(card.lazyTabRefresh, isTrue, reason: 'Extra slots refresh on tab return only when they are on screen');
      }
      expect(ads.requests, hasLength(1), reason: 'Only the first visible ad loads; distant slots are not preloaded');
      FixedScrollMetrics metrics(AxisDirection direction) => FixedScrollMetrics(
        minScrollExtent: 0,
        maxScrollExtent: 5000,
        pixels: 100,
        viewportDimension: 700,
        axisDirection: direction,
        devicePixelRatio: 1,
      );
      // A user drag: ScrollStart, then updates. delta > 0 = scrolling forward (content moves up), < 0 = back.
      void scroll(AxisDirection direction, {bool dragged = true, double delta = 20, bool start = true}) {
        final context = tester.element(find.byType(SingleChildScrollView));
        if (start) {
          ScrollStartNotification(
            metrics: metrics(direction),
            context: context,
            dragDetails: dragged ? DragStartDetails() : null,
          ).dispatch(context);
        }
        ScrollUpdateNotification(
          metrics: metrics(direction),
          context: context,
          scrollDelta: delta,
          dragDetails: dragged ? DragUpdateDetails(globalPosition: Offset.zero) : null,
        ).dispatch(context);
      }

      expect(ads.refills, 0, reason: 'No repeat-ad preload when Home opens');
      expect(cards.every((c) => c.loadOnce), isTrue, reason: 'reloadOnScrollHome: one request per Home slot');
      scroll(AxisDirection.right);
      scroll(AxisDirection.down, dragged: false);
      expect(ads.refills, 0, reason: 'Horizontal/programmatic scrolling cannot warm the cache');
      scroll(AxisDirection.down, delta: -30);
      expect(ads.refills, 0, reason: 'Scrolling BACK never preloads');
      scroll(AxisDirection.down);
      expect(ads.refills, 1, reason: 'User vertical FORWARD scroll warms one shared cache');
      scroll(AxisDirection.down, start: false);
      scroll(AxisDirection.down, start: false);
      expect(ads.refills, 1, reason: 'One warm-up per drag, not per scroll update');
      scroll(AxisDirection.down, delta: -30);
      expect(ads.refills, 1, reason: 'Scrolling back again still requests nothing');
      final extra = find.byType(NativeAdCard).at(1);
      await tester.ensureVisible(extra);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 1));
      VisibilityDetectorController.instance.notifyNow();
      await tester.pump();
      expect(
        ads.requests.length,
        inInclusiveRange(2, cards.length),
        reason: 'Only slots reached by scrolling request ads',
      );
      final loads = ads.requests.length;
      shell.tabIndex.value = 1;
      shell.tabIndex.value = 0;
      await tester.pump();
      expect(ads.requests, hasLength(loads), reason: 'Tab switching cannot preload hidden extra slots');
      expect(shell.homeVisits, 2, reason: 'Coming back to Home counts as a new visit');
      final warmed = ads.refills;
      scroll(AxisDirection.down);
      expect(ads.refills, warmed, reason: 'After a tab return, scrolling no longer preloads (slots load when visible)');
      await RemoteConfigService.initialize(
        loadJson: () async => jsonEncode({
          'initialFlowAds': {'nat_home_repeat': true, 'nat_home_row_count': interval, 'reloadOnScrollHome': false},
        }),
      );
      await tester.pump();
      final before = ads.refills;
      scroll(AxisDirection.down);
      expect(ads.refills, before, reason: 'reloadOnScrollHome=false: scrolling requests nothing');
      expect(
        tester.widgetList<NativeAdCard>(find.byType(NativeAdCard)).skip(1).every((c) => !c.loadOnce),
        isTrue,
        reason: 'reloadOnScrollHome=false: slots load on visibility like before',
      );
      expect(
        tester
            .widgetList<NativeAdCard>(find.byType(NativeAdCard))
            .skip(1)
            .every((c) => c.lazyTabRefresh && c.refreshOnTab != null),
        isTrue,
        reason: 'Repeated slots still refresh lazily on return when scroll preloading is disabled',
      );
      await config(false, interval);
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      expect(find.byType(NativeAdCard), findsOneWidget);
      scroll(AxisDirection.down);
      expect(ads.refills, 1, reason: 'Repeat switch off also disables scroll preload');
      await config(true, 4);
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      expect(find.byType(NativeAdCard), findsNWidgets(1 + remaining.length ~/ 4));
      await tester.pumpWidget(const SizedBox.shrink());
      for (final pending in ads.requests) {
        if (!pending.isCompleted) pending.complete(null);
      }
      await tester.pump();
      VisibilityDetectorController.instance.notifyNow();
      await tester.pump(const Duration(milliseconds: 500));
      Get.reset();
    });
  }
}
