import 'dart:async';
import 'dart:convert';

import 'package:battery_customize/app/Widgets/native_ad_card.dart';
import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/onboarding_strings.dart';
import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:battery_customize/app/data/services/app_state_service.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/modules/onboarding/controllers/onboarding_controller.dart';
import 'package:battery_customize/app/modules/onboarding/views/onboarding_full_ad_page.dart';
import 'package:battery_customize/app/modules/onboarding/views/onboarding_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

class _Ads extends AdService {
  final pending = <AdKey, Completer<NativeAd?>>{};
  @override
  bool get isSupported => true;
  @override
  bool willShow(AdKey key) => !AppStateService.to.isPremium.value && RemoteConfigService.shouldShowAdForKey(key.key);
  @override
  Future<void> preloadNative(AdKey key) async {}
  @override
  Future<NativeAd?> loadNative(AdKey key) {
    if (!willShow(key)) return Future.value(null);
    return (pending[key] ??= Completer<NativeAd?>()).future;
  }
}

void main() {
  late _Ads ads;
  late OnboardingController controller;
  late Duration oldVisibilityInterval;

  Future<void> config({bool first = true, bool second = true, bool full = false}) => RemoteConfigService.initialize(
    loadJson: () async => jsonEncode({
      'initialFlowAds': {'nat_ob1': first, 'nat_ob2': second, 'nat_ob3': true, 'nat_ob_full': full},
    }),
  );

  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
    Get.put(AppStateService());
    await config();
    ads = _Ads()..ready.value = true;
    Get.put<AdService>(ads);
    controller = Get.put(OnboardingController());
    oldVisibilityInterval = VisibilityDetectorController.instance.updateInterval;
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
  });
  tearDown(() {
    VisibilityDetectorController.instance.updateInterval = oldVisibilityInterval;
    Get.delete<AdService>(force: true);
    Get.delete<OnboardingController>(force: true);
    Get.reset();
  });

  Future<void> mount(WidgetTester tester, {double height = 800, Widget? screen}) async {
    tester.view.physicalSize = Size(360, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => GetMaterialApp(home: screen ?? const OnboardingView()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  for (final height in [640.0, 800.0]) {
    testWidgets('all onboarding pages keep controls fixed after native failure at height $height', (tester) async {
      await mount(tester, height: height);
      for (var i = 0; i < OnboardingController.adKeys.length; i++) {
        if (i > 0) {
          controller.pageController.jumpToPage(i);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
        }
        final key = OnboardingController.adKeys[i];
        final button = find.text(i == 2 ? OnboardingStrings.getStarted : OnboardingStrings.next);
        final before = tester.getRect(button);
        final slot = tester.getSize(find.byType(NativeAdCard));
        expect(slot.height, key.nativeStyle.height);
        expect(ads.pending, contains(key));
        ads.pending[key]!.complete(null);
        await tester.pump();
        expect(tester.getRect(button), before, reason: '${key.key} failure must not move controls');
        expect(tester.getSize(find.byType(NativeAdCard)), slot);
        expect(find.byType(NativeAdShimmer), findsNothing);
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('purchased onboarding fills available space without any ad at height $height', (tester) async {
      await config(full: true);
      AppStateService.to.isPremium.value = true;
      await mount(tester, height: height);
      expect(find.byType(NativeAdCard), findsNothing);
      expect(find.byType(OnboardingFullAd), findsNothing);
      expect(controller.hasAdPage, isFalse);
      expect(ads.pending, isEmpty);
      expect(tester.getRect(find.text(OnboardingStrings.next)).bottom, greaterThan(height - 70));
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('config-disabled native reserves no slot while separate full-screen ad stays enabled', (tester) async {
    await config(first: false, full: true);
    await mount(tester);
    expect(find.byType(NativeAdCard), findsNothing);
    expect(tester.getRect(find.text(OnboardingStrings.next)).bottom, greaterThan(730));
    expect(ads.pending.containsKey(AdKey.nativeOb1), isFalse);
    expect(controller.hasAdPage, isTrue);
    expect(find.byType(OnboardingFullAd), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('next page uses its own disabled flag instead of retaining previous ad space', (tester) async {
    await config(second: false);
    await mount(tester);
    final before = tester.getRect(find.text(OnboardingStrings.next));
    controller.next();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 500));
    expect(controller.page.value, 1);
    expect(find.byType(NativeAdCard), findsNothing);
    expect(tester.getRect(find.text(OnboardingStrings.next)).top, greaterThan(before.top));
    expect(ads.pending.containsKey(AdKey.nativeOb2), isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('other screens retain native collapse-on-failure behavior', (tester) async {
    await mount(
      tester,
      screen: const Scaffold(
        body: Column(
          children: [
            Expanded(child: SizedBox()),
            NativeAdCard(placement: AdKey.nativeOb1),
          ],
        ),
      ),
    );
    expect(tester.getSize(find.byType(NativeAdCard)).height, AdKey.nativeOb1.nativeStyle.height);
    ads.pending[AdKey.nativeOb1]!.complete(null);
    await tester.pump();
    expect(tester.getSize(find.byType(NativeAdCard)).height, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
