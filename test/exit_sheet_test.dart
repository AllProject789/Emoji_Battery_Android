// ignore_for_file: implementation_imports

import 'package:battery_customize/app/Widgets/custom_btn.dart';
import 'package:battery_customize/app/Widgets/native_ad_card.dart';
import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/home_strings.dart';
import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:battery_customize/app/data/translations/app_translations.dart';
import 'package:battery_customize/app/modules/main/controllers/main_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/src/ad_instance_manager.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:visibility_detector/visibility_detector.dart';

class _Ads extends AdService {
  final requested = <AdKey>[];
  final preloaded = <AdKey>[];
  ({NativeAd ad, NativeStyle style})? cached;
  int cacheChecks = 0;
  @override
  ({NativeAd ad, NativeStyle style})? takeCachedNativeForExit() {
    cacheChecks++;
    if (!willShow(AdKey.nativeExit)) return null;
    final result = cached;
    cached = null;
    return result;
  }

  @override
  bool get isSupported => true;
  @override
  bool willShow(AdKey key) => key == AdKey.nativeExit && RemoteConfigService.shouldShowAdForKey(key.key);
  @override
  Future<void> preloadNative(AdKey key) async => preloaded.add(key);
  @override
  Future<NativeAd?> loadNative(AdKey key) {
    requested.add(key);
    return Future.value(null);
  }
}

void main() {
  late _Ads ads;
  late MainShellController controller;
  late Duration oldVisibility;
  var exits = 0;
  final fixtures = <NativeAd>[];
  final disposed = <int>[];

  Future<NativeAd> cacheAd(NativeStyle style) async {
    final ad = NativeAd(
      adUnitId: 'cached-${style.name}',
      factoryId: style.factoryId,
      listener: NativeAdListener(),
      request: const AdRequest(),
    );
    await ad.load();
    fixtures.add(ad);
    ads.cached = (ad: ad, style: style);
    return ad;
  }

  setUp(() async {
    Get.testMode = true;
    Get.addTranslations(AppTranslations().keys);
    Get.locale = const Locale('en');
    Get.fallbackLocale = const Locale('en');
    await RemoteConfigService.initialize();
    ads = _Ads()..ready.value = true;
    Get.put<AdService>(ads);
    controller = Get.put(MainShellController());
    exits = 0;
    fixtures.clear();
    disposed.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      instanceManager.channel,
      (call) async {
        if (call.method == 'disposeAd') disposed.add((call.arguments as Map)['adId'] as int);
        return null;
      },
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
    oldVisibility = VisibilityDetectorController.instance.updateInterval;
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') exits++;
        return null;
      },
    );
  });
  tearDown(() async {
    for (final ad in fixtures) {
      if (instanceManager.adIdFor(ad) != null) await ad.dispose();
    }
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      instanceManager.channel,
      null,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform_views,
      null,
    );
    VisibilityDetectorController.instance.updateInterval = oldVisibility;
    Get.delete<AdService>(force: true);
    Get.delete<MainShellController>(force: true);
    Get.reset();
    Get.locale = const Locale('en');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
  });

  Future<void> mount(
    WidgetTester tester, {
    String locale = 'en',
    double width = 360,
    double height = 800,
    double scale = 1,
  }) async {
    Get.locale = Locale(locale);
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => GetMaterialApp(
          locale: Locale(locale),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
            child: Directionality(textDirection: locale == 'ar' ? TextDirection.rtl : TextDirection.ltr, child: child!),
          ),
          home: Scaffold(
            body: Center(
              child: TextButton(onPressed: controller.handleBack, child: const Text('Open exit')),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Open exit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
  }

  Future<void> close(WidgetTester tester, Finder button) async {
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
  }

  testWidgets('exit sheet opens without an ad or request when cache is empty', (tester) async {
    expect(ads.requested, isEmpty);
    await mount(tester);
    expect(Get.isBottomSheetOpen, isTrue);
    expect(find.byType(Dialog), findsNothing);
    expect(find.byType(NativeAdCard), findsNothing);
    expect(find.byType(AdWidget), findsNothing);
    expect(find.byType(NativeAdShimmer), findsNothing);
    expect(ads.cacheChecks, 1);
    expect(ads.requested, isEmpty);
    expect(ads.preloaded, isEmpty);
    expect(RemoteConfigService.shouldPreloadAdForKey('nat_exit'), isFalse);
    final left = tester.getRect(find.byType(AppOutlinedButton));
    final right = tester.getRect(find.byType(AppGradientButton));
    expect(tester.widget<AppOutlinedButton>(find.byType(AppOutlinedButton)).title, HomeStrings.exitConfirm);
    expect(tester.widget<AppGradientButton>(find.byType(AppGradientButton)).title, HomeStrings.exitCancel);
    expect(left.center.dx, lessThan(right.center.dx));
    expect(right.bottom, lessThanOrEqualTo(800));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('highlighted Back to App dismisses without exiting', (tester) async {
    await mount(tester);
    await close(tester, find.byType(AppGradientButton));
    expect(Get.isBottomSheetOpen, isFalse);
    expect(exits, 0);
    expect(find.text('Open exit'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('left Exit confirms and closes the app', (tester) async {
    await mount(tester);
    await close(tester, find.byType(AppOutlinedButton));
    expect(exits, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('repeated back does not stack sheets; outside dismissal stays in app', (tester) async {
    await mount(tester);
    await controller.handleBack();
    expect(ads.cacheChecks, 1);
    expect(find.byKey(const ValueKey('exit_sheet')), findsOneWidget);
    await tester.tapAt(const Offset(180, 25));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(Get.isBottomSheetOpen, isFalse);
    expect(exits, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a later cached ad cannot change an already-open compact sheet', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await mount(tester);
    final before = tester.getRect(find.byKey(const ValueKey('exit_sheet')));
    await cacheAd(NativeStyle.media);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.getRect(find.byKey(const ValueKey('exit_sheet'))), before);
    expect(find.byType(AdWidget), findsNothing);
    expect(ads.cached, isNotNull, reason: 'Later cache remains available, never injected into this open sheet');
    expect(ads.requested, isEmpty);
    await close(tester, find.byType(AppGradientButton));
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride = null;
  });

  for (final style in NativeStyle.values.where((style) => style.height > 0)) {
    testWidgets('cached ${style.name} uses its real fixed height, makes no request and is disposed on close', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final ad = await cacheAd(style);
      final id = instanceManager.adIdFor(ad)!;
      await mount(tester);
      expect(tester.widget<AdWidget>(find.byType(AdWidget)).ad, same(ad));
      expect(tester.getSize(find.byKey(const ValueKey('exit_cached_native'))).height, style.height);
      expect(ads.requested, isEmpty);
      expect(ads.preloaded, isEmpty);
      final before = tester.getRect(find.byKey(const ValueKey('exit_sheet')));
      await tester.pump(const Duration(seconds: 3));
      expect(tester.getRect(find.byKey(const ValueKey('exit_sheet'))), before);
      await RemoteConfigService.initialize(loadJson: () async => '{"initialFlowAds":{"nat_exit":false}}');
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(AdWidget), findsNothing);
      expect(
        tester.getRect(find.byKey(const ValueKey('exit_sheet'))),
        before,
        reason: 'Disabling serving can hide an ad, but cannot resize this open sheet',
      );
      expect(ads.requested, isEmpty);
      expect(ads.preloaded, isEmpty);
      await close(tester, find.byType(AppGradientButton));
      expect(disposed, contains(id));
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    });
  }

  for (final style in [NativeStyle.media, NativeStyle.large]) {
    for (final locale in ['en', 'ar']) {
      testWidgets('cached ${style.name} keeps actions usable on short narrow screen ($locale)', (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        await cacheAd(style);
        await mount(tester, locale: locale, width: 320, height: 640, scale: 1.3);
        final before = tester.getRect(find.byKey(const ValueKey('exit_sheet')));
        expect(before.height, lessThanOrEqualTo(640 * 0.9));
        expect(find.byType(AppOutlinedButton).hitTestable(), findsOneWidget);
        expect(find.byType(AppGradientButton).hitTestable(), findsOneWidget);
        expect(tester.getSize(find.byKey(const ValueKey('exit_cached_native'))).height, style.height);
        await tester.pump(const Duration(seconds: 2));
        expect(tester.getRect(find.byKey(const ValueKey('exit_sheet'))), before);
        expect(ads.requested, isEmpty);
        expect(tester.takeException(), isNull);
        await close(tester, find.byType(AppGradientButton));
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride = null;
      });
    }
  }

  for (final locale in ['en', 'de', 'ar', 'ru']) {
    testWidgets('actions fit a short narrow screen with larger text ($locale)', (tester) async {
      await mount(tester, locale: locale, width: 320, height: 640, scale: 1.3);
      final left = tester.getRect(find.byType(AppOutlinedButton));
      final right = tester.getRect(find.byType(AppGradientButton));
      expect(left.center.dx, lessThan(right.center.dx));
      expect(left.left, greaterThanOrEqualTo(0));
      expect(right.right, lessThanOrEqualTo(320));
      expect(right.bottom, lessThanOrEqualTo(640));
      expect(tester.takeException(), isNull);
      await close(tester, find.byType(AppGradientButton));
      expect(exits, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
