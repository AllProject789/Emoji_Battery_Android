// The SDK bridge is mocked using its own codec/instance registry; no real ads are requested.
// ignore_for_file: implementation_imports

import 'package:battery_customize/app/Widgets/ad_loading_dialog.dart';
import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/app_strings.dart';
import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:battery_customize/app/modules/welcome_back/welcome_back_view.dart';
import 'package:battery_customize/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:google_mobile_ads/src/ad_instance_manager.dart';

class _TestAds extends AdService {
  @override
  List<String> unitIdsFor(AdKey key) => ['test-${key.key}'];
  @override
  bool willShow(AdKey key) => RemoteConfigService.shouldShowAdForKey(key.key);
  @override
  bool get canShow => true;

  @override
  bool allowed(AdKey key) => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _TestAds ads;
  final loadedIds = <int>[];
  final events = <String>[];
  var showFails = false;

  setUp(() async {
    Get.testMode = true;
    await RemoteConfigService.initialize();
    ads = _TestAds();
    Get.put<AdService>(ads, permanent: true);
    loadedIds.clear();
    events.clear();
    showFails = false;
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(instanceManager.channel, (call) async {
      final args = call.arguments as Map?;
      if (call.method == 'loadRewardedAd' || call.method == 'loadAppOpenAd') {
        loadedIds.add(args!['adId'] as int);
        // Finish the automatic post-reward preload too, so its bounded
        // request does not remain pending after this presentation test.
        if (call.method == 'loadRewardedAd' && loadedIds.length > 1) {
          final ad = instanceManager.adFor(loadedIds.last) as RewardedAd;
          ad.rewardedAdLoadCallback.onAdFailedToLoad(LoadAdError(3, 'test', 'no fill', null));
        }
      }
      if (call.method == 'setImmersiveMode') events.add('sdkImmersive:${args!['immersiveModeEnabled']}');
      if (call.method == 'showAdWithoutView') {
        events.add('show');
        if (showFails) throw PlatformException(code: 'show_failed');
      }
      return null;
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemChrome.setEnabledSystemUIMode') events.add(call.arguments as String);
      return null;
    });
  });

  tearDown(() async {
    Get.delete<AdService>(force: true);
    hideAdLoadingDialog();
    for (final id in loadedIds) {
      await instanceManager.adFor(id)?.dispose();
    }
    Get.reset();
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(instanceManager.channel, null);
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
  });

  Future<void> mount(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => GetMaterialApp(
          home: const Scaffold(body: Text('Home / Unlock sheet')),
          getPages: [GetPage(name: Routes.welcomeBack, page: () => const WelcomeBackView())],
        ),
      ),
    );
    await tester.pump();
  }

  Future<RewardedAd> loadRewarded(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final ad = instanceManager.adFor(loadedIds.first) as RewardedAd;
    ad.rewardedAdLoadCallback.onAdLoaded(ad);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    return ad;
  }

  for (final earned in [false, true]) {
    testWidgets('rewarded uses interstitial presentation and returns earned=$earned only after close', (tester) async {
      await mount(tester);
      final outcome = ads.showRewarded();
      final ad = await loadRewarded(tester);
      expect(events.take(3), ['SystemUiMode.immersive', 'sdkImmersive:true', 'show']);
      expect(find.text(AppStrings.loadingAds), findsOneWidget);
      expect(ads.canRefreshInlineAdsOnResume, isFalse);
      if (earned) ad.onUserEarnedRewardCallback!(ad, RewardItem(1, 'test'));
      expect(ads.showingFullScreen, isTrue);
      ad.fullScreenContentCallback!.onAdDismissedFullScreenContent!(ad);
      expect(await outcome, earned ? AdOutcome.earned : AdOutcome.dismissed);
      await tester.pump();
      expect(find.text(AppStrings.loadingAds), findsNothing);
      expect(ads.showingFullScreen, isFalse);
      expect(events.last, 'SystemUiMode.edgeToEdge');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('rewarded show failure restores the screen and remains unavailable', (tester) async {
    await mount(tester);
    showFails = true;
    final outcome = ads.showRewarded();
    await loadRewarded(tester);
    expect(await outcome, AdOutcome.unavailable);
    await tester.pump();
    expect(find.text(AppStrings.loadingAds), findsNothing);
    expect(ads.showingFullScreen, isFalse);
    expect(events.last, 'SystemUiMode.edgeToEdge');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('unavailable rewarded ad does not leave the loader blocking Apply', (tester) async {
    await mount(tester);
    final outcome = ads.showRewarded(wait: Duration.zero);
    await tester.pump();
    expect(await outcome, AdOutcome.unavailable);
    await tester.pump();
    expect(find.text(AppStrings.loadingAds), findsNothing);
    expect(ads.showingFullScreen, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('app-open stays over Welcome Back, configures immersive and returns Home after close', (tester) async {
    await mount(tester);
    Get.toNamed(Routes.welcomeBack);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1700));
    final ad = instanceManager.adFor(loadedIds.first) as AppOpenAd;
    ad.adLoadCallback.onAdLoaded(ad);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump();
    expect(Get.currentRoute, Routes.welcomeBack);
    expect(events.take(3), ['SystemUiMode.immersive', 'sdkImmersive:true', 'show']);
    expect(ads.canRefreshInlineAdsOnResume, isFalse);
    ad.fullScreenContentCallback!.onAdDismissedFullScreenContent!(ad);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(Get.currentRoute, isNot(Routes.welcomeBack));
    expect(find.text('Home / Unlock sheet'), findsOneWidget);
    expect(ads.showingFullScreen, isFalse);
    expect(events.last, 'SystemUiMode.edgeToEdge');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('live app-open disable closes Welcome Back before its intro timer loads an ad', (tester) async {
    await mount(tester);
    Get.toNamed(Routes.welcomeBack);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(Get.currentRoute, Routes.welcomeBack);
    await RemoteConfigService.initialize(loadJson: () async => '{"initialFlowAds":{"open_ad":false}}');
    await tester.pump(const Duration(milliseconds: 500));
    expect(Get.currentRoute, isNot(Routes.welcomeBack));
    await tester.pump(const Duration(seconds: 2));
    expect(loadedIds, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
