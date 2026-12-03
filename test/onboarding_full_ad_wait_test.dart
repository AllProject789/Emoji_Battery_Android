import 'dart:async';

import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:battery_customize/app/modules/onboarding/controllers/onboarding_controller.dart';
import 'package:battery_customize/app/modules/onboarding/views/onboarding_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class _Ads extends AdService {
  final responses = <Completer<NativeAd?>>[];
  @override
  bool willShow(AdKey key) => key == AdKey.nativeObFull;
  @override
  Future<void> preloadNative(AdKey key) async {}
  @override
  Future<NativeAd?> loadNative(AdKey key) {
    if (key != AdKey.nativeObFull) return Future.value(null);
    final response = Completer<NativeAd?>();
    responses.add(response);
    return response.future;
  }
}

class _LateAd extends NativeAd {
  _LateAd() : super(adUnitId: 'mock', factoryId: 'adFull', request: const AdRequest(), listener: NativeAdListener());
  bool disposed = false;
  @override
  Future<void> dispose() async => disposed = true;
}

void main() {
  late _Ads ads;
  late OnboardingController controller;

  setUp(() async {
    Get.testMode = true;
    await RemoteConfigService.initialize(loadJson: () async => '{"initialFlowAds":{"nat_ob_full":true}}');
    ads = _Ads();
    Get.put<AdService>(ads);
    controller = Get.put(OnboardingController());
  });
  tearDown(() {
    Get.delete<AdService>(force: true);
    Get.delete<OnboardingController>(force: true);
    Get.reset();
  });

  Future<void> mount(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => const GetMaterialApp(home: OnboardingView()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> enter(WidgetTester tester) async {
    controller.pageController.jumpToPage(OnboardingController.adIndex);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(controller.adActive.value, isTrue);
    expect(controller.adCanLeave.value, isFalse);
  }

  Future<void> finishSkip(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(controller.adActive.value, isFalse);
    expect(controller.page.value, 2);
    expect(controller.pageController.page, closeTo(3, 0.01));
  }

  testWidgets('visible page waits for load result, then skips on failure', (tester) async {
    await mount(tester);
    await enter(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(controller.adActive.value, isTrue);
    expect(controller.adCanLeave.value, isFalse);
    ads.responses.single.complete(null);
    await finishSkip(tester);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a swipe from page two cannot fly past the loading ad page', (tester) async {
    await mount(tester);
    controller.pageController.jumpToPage(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.fling(find.byType(PageView), const Offset(-900, 0), 5000);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(controller.adActive.value, isTrue);
    expect(controller.adCanLeave.value, isFalse);
    expect(controller.pageController.page, closeTo(2, 0.01));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('repeated Next taps during the transition stop at the loading ad page', (tester) async {
    await mount(tester);
    controller.pageController.jumpToPage(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    controller.next();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    controller.next();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(controller.adActive.value, isTrue);
    expect(controller.adCanLeave.value, isFalse);
    expect(controller.pageController.page, closeTo(2, 0.01));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('off-screen preload failure retries when the page becomes visible', (tester) async {
    await mount(tester);
    ads.responses.single.complete(null);
    await tester.pump();
    await enter(tester);
    expect(ads.responses, hasLength(2));
    await tester.pump(const Duration(seconds: 2));
    expect(controller.adActive.value, isTrue);
    expect(controller.adCanLeave.value, isFalse);
    ads.responses.last.complete(null);
    await finishSkip(tester);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('six-second deadline starts on entry rather than off-screen preload', (tester) async {
    await mount(tester);
    await tester.pump(const Duration(seconds: 8));
    await enter(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(controller.adActive.value, isTrue);
    expect(controller.adCanLeave.value, isFalse);
    await tester.pump(const Duration(seconds: 1));
    expect(controller.adCanLeave.value, isTrue);
    await finishSkip(tester);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('late result after timeout is disposed without showing or blocking the next page', (tester) async {
    await mount(tester);
    await enter(tester);
    await tester.pump(const Duration(seconds: 6));
    await finishSkip(tester);
    final late = _LateAd();
    ads.responses.single.complete(late);
    await tester.pump();
    expect(late.disposed, isTrue);
    expect(controller.page.value, 2);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('leaving or closing cancels the visible-page timeout', (tester) async {
    await mount(tester);
    await enter(tester);
    controller.pageController.jumpToPage(1);
    await tester.pump();
    await tester.pump(const Duration(seconds: 7));
    await tester.pump(const Duration(milliseconds: 500));
    expect(controller.adActive.value, isFalse);
    expect(controller.page.value, 1);
    expect(controller.pageController.page, closeTo(1, 0.01));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a load exception also skips instead of leaving a blocked page', (tester) async {
    await mount(tester);
    await enter(tester);
    ads.responses.single.completeError(StateError('SDK unavailable'));
    await finishSkip(tester);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
