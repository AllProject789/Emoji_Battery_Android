// ignore_for_file: implementation_imports
import 'dart:async';

import 'package:battery_customize/app/Widgets/native_ad_card.dart';
import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:google_mobile_ads/src/ad_instance_manager.dart';
import 'package:shimmer/shimmer.dart';
import 'package:visibility_detector/visibility_detector.dart';

class _Ads extends AdService {
  bool enabled = true;
  int requests = 0;
  final pending = Completer<BannerAd?>();
  @override
  bool get isSupported => true;
  @override
  bool willShow(AdKey key) => enabled;
  @override
  Future<BannerAd?> loadBanner(AdKey key) {
    requests++;
    return pending.future;
  }
}

void main() {
  for (final loaded in [false, true]) {
    testWidgets('Notch footer shimmers until banner result (loaded=$loaded)', (tester) async {
      Get.testMode = true;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final ads = Get.put<AdService>(_Ads()) as _Ads;
      final oldInterval = VisibilityDetectorController.instance.updateInterval;
      VisibilityDetectorController.instance.updateInterval = Duration.zero;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        instanceManager.channel,
        (_) async => null,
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
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        if (!ads.pending.isCompleted) ads.pending.complete(null);
        await tester.pump();
        VisibilityDetectorController.instance.updateInterval = oldInterval;
        Get.reset();
        debugDefaultTargetPlatformOverride = null;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          instanceManager.channel,
          null,
        );
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform_views,
          null,
        );
      });
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 800),
          builder: (_, _) => const MaterialApp(
            home: Scaffold(bottomNavigationBar: BannerAdCard(placement: AdKey.bannerNotch)),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(Shimmer), findsOneWidget, reason: 'SDK startup must also have shimmer, not a white strip');
      expect(ads.requests, 0);
      ads.ready.value = true;
      await tester.pump(const Duration(milliseconds: 200));
      expect(ads.requests, 1);
      expect(find.byType(Shimmer), findsOneWidget);
      BannerAd? banner;
      if (loaded) {
        banner = BannerAd(
          adUnitId: 'fake',
          size: AdSize.banner,
          request: const AdRequest(),
          listener: BannerAdListener(),
        );
        await banner.load();
      }
      ads.pending.complete(banner);
      await tester.pump();
      await tester.pump();
      expect(find.byType(Shimmer), findsNothing);
      expect(find.byType(AdWidget), loaded ? findsOneWidget : findsNothing);
      expect(ads.requests, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    });
  }

  testWidgets('disabled Notch banner has no shimmer or reserved footer before SDK ready', (tester) async {
    Get.testMode = true;
    final ads = Get.put<AdService>(_Ads()..enabled = false) as _Ads;
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => const MaterialApp(
          home: Scaffold(bottomNavigationBar: BannerAdCard(placement: AdKey.bannerNotch)),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(Shimmer), findsNothing);
    expect(tester.getSize(find.byType(BannerAdCard)).height, 0);
    expect(ads.requests, 0);
    await tester.pumpWidget(const SizedBox.shrink());
    VisibilityDetectorController.instance.notifyNow();
    Get.reset();
  });
}
