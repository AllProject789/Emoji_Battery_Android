import 'dart:async';
import 'dart:convert';
import 'package:battery_customize/app/Widgets/grid_with_ad.dart';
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
  final pending = Completer<NativeAd?>();
  @override
  bool get isSupported => true;
  @override
  bool willShow(AdKey key) => RemoteConfigService.shouldShowAdForKey(key.key);
  @override
  Future<NativeAd?> loadNative(AdKey key) => willShow(key) ? pending.future : Future.value(null);
}

void main() {
  for (final placement in [AdKey.nativeNotch, AdKey.nativeTroll, AdKey.nativeBackgrounds]) {
    for (final enabled in [true, false]) {
      testWidgets('${placement.key} preserves loaded spacing and removes failed/disabled ad gaps (enabled=$enabled)', (
        tester,
      ) async {
        Get.testMode = true;
        await RemoteConfigService.initialize(
          loadJson: () async => jsonEncode({
            'initialFlowAds': {placement.key: enabled, 'nat_bg_count': 1},
          }),
        );
        final ads = Get.put<AdService>(_Ads()) as _Ads;
        ads.ready.value = true;
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        final oldInterval = VisibilityDetectorController.instance.updateInterval;
        VisibilityDetectorController.instance.updateInterval = Duration.zero;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          VisibilityDetectorController.instance.updateInterval = oldInterval;
          Get.reset();
        });
        final wallpaper = placement == AdKey.nativeBackgrounds;
        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(360, 800),
            builder: (_, _) => GetMaterialApp(
              home: wallpaper
                  ? const BackgroundsView()
                  : Scaffold(
                      body: SingleChildScrollView(
                        child: GridWithAd(
                          itemCount: 6,
                          ad: NativeAdCard(
                            placement: placement,
                            margin: EdgeInsets.only(top: 12.h, bottom: 2.h),
                          ),
                          itemBuilder: (_, i) => SizedBox.expand(key: ValueKey('tile_$i')),
                        ),
                      ),
                    ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        final first = find.byKey(ValueKey(wallpaper ? MockCatalog.backgrounds[0].id : 'tile_0'));
        final next = find.byKey(ValueKey(wallpaper ? MockCatalog.backgrounds[1].id : 'tile_3'));
        double gap() => tester.getRect(next).top - tester.getRect(first).bottom;
        expect(
          gap(),
          closeTo(
            enabled
                ? 214
                : wallpaper
                ? 12
                : 10,
            0.1,
          ),
        );
        if (enabled) {
          ads.pending.complete(null);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await tester.pump(const Duration(seconds: 1));
          expect(
            gap(),
            closeTo(wallpaper ? 12 : 10, 0.1),
            reason: 'Only the normal item/row gap remains after no-fill',
          );
        }
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpWidget(const SizedBox.shrink());
        if (!ads.pending.isCompleted) ads.pending.complete(null);
        await tester.pump();
        VisibilityDetectorController.instance.notifyNow();
      });
    }
  }
}
