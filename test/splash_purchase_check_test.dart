import 'dart:async';

import 'package:battery_customize/app/Widgets/native_ad_card.dart';
import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:battery_customize/app/data/services/app_state_service.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/data/services/subscription_service.dart';
import 'package:battery_customize/app/data/splash_strings.dart';
import 'package:battery_customize/app/modules/splash/controllers/splash_controller.dart';
import 'package:battery_customize/app/modules/splash/views/splash_view.dart';
import 'package:battery_customize/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Subscriptions extends SubscriptionService {
  late final result = Completer<void>();
  @override
  Future<void> init() => result.future;
}

class _Ads extends AdService {
  var starts = 0;
  var splashShows = 0;
  final preloads = <AdKey>[];
  Completer<void>? sdkGate;
  Completer<void>? splashGate;
  @override
  Future<void> init() async {
    starts++;
    await sdkGate?.future;
  }

  @override
  Future<void> showSplashInterstitial() async {
    splashShows++;
    await splashGate?.future;
  }

  @override
  Future<void> preloadNative(AdKey key) async => preloads.add(key);
}

void main() {
  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({'language_code': 'en', 'onboarding_done': true});
    await StorageService.init();
    await RemoteConfigService.initialize(loadJson: () async => '{}');
    Get.put(AppStateService());
  });
  tearDown(Get.reset);

  testWidgets('Language preload starts at SDK readiness before splash ad dismisses, without a second preload', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
    final subs = Get.put<SubscriptionService>(_Subscriptions()) as _Subscriptions;
    subs.result.complete();
    final ads = Get.put<AdService>(_Ads()) as _Ads;
    ads.sdkGate = Completer<void>();
    ads.splashGate = Completer<void>();
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => GetMaterialApp(
          initialRoute: Routes.splash,
          getPages: [
            GetPage(
              name: Routes.splash,
              page: () => const SplashView(),
              binding: BindingsBuilder(() {
                Get.put(SplashController());
              }),
            ),
            GetPage(
              name: Routes.language,
              page: () => const Scaffold(body: Text('Language test')),
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(ads.starts, 1);
    expect(ads.preloads, isEmpty);
    ads.sdkGate!.complete();
    await tester.pump();
    expect(ads.preloads, [AdKey.nativeLanguage]);
    expect(ads.splashShows, 0);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 150));
    expect(ads.splashShows, 1);
    expect(Get.currentRoute, Routes.splash);
    expect(ads.preloads, [AdKey.nativeLanguage]);
    ads.splashGate!.complete();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(Get.currentRoute, Routes.language);
    expect(ads.preloads, [AdKey.nativeLanguage]);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  for (final premium in [true, false]) {
    testWidgets('splash waits for purchase check, then follows premium=$premium flow', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final subs = Get.put<SubscriptionService>(_Subscriptions()) as _Subscriptions;
      final ads = Get.put<AdService>(_Ads()) as _Ads;
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 800),
          builder: (_, _) => GetMaterialApp(
            initialRoute: Routes.splash,
            getPages: [
              GetPage(
                name: Routes.splash,
                page: () => const SplashView(),
                binding: BindingsBuilder(() {
                  Get.put(SplashController());
                }),
              ),
              GetPage(
                name: Routes.main,
                page: () => const Scaffold(body: Text('Home test')),
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      // Even beyond the normal splash timer, no ads or navigation until status arrives.
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(milliseconds: 150));
      expect(Get.currentRoute, Routes.splash);
      expect(ads.starts, 0);
      expect(ads.splashShows, 0);
      expect(find.text(SplashStrings.loading), findsOneWidget);
      expect(find.byType(NativeAdCard), findsNothing);

      AppStateService.to.isPremium.value = premium;
      subs.result.complete();
      await tester.pump();
      expect(ads.starts, premium ? 0 : 1);
      expect(ads.splashShows, premium ? 0 : 1);
      expect(ads.preloads, premium ? isEmpty : [AdKey.nativeHome]);
      if (premium) expect(find.text(SplashStrings.adNotice), findsNothing);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(Get.currentRoute, Routes.main);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
