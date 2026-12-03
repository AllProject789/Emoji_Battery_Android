import 'dart:async';

import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:battery_customize/app/data/services/app_state_service.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/modules/sticker/controllers/sticker_library_controller.dart';
import 'package:battery_customize/app/modules/sticker/views/sticker_library_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

class _Ads extends AdService {
  final requests = <Completer<NativeAd?>>[];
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
  testWidgets('Sticker Details nine-item tabs retry collapsed no-fill without overlapping loads', (tester) async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
    Get.put(AppStateService());
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    await RemoteConfigService.initialize(loadJson: () async => '{"initialFlowAds":{"nat_stk_lib_count":2}}');
    final ads = Get.put<AdService>(_Ads()) as _Ads;
    ads.ready.value = true;
    final controller = Get.put(StickerLibraryController());
    final interval = VisibilityDetectorController.instance.updateInterval;
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      for (final pending in ads.requests) {
        if (!pending.isCompleted) pending.complete(null);
      }
      await tester.pump();
      VisibilityDetectorController.instance.updateInterval = interval;
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      Get.reset();
    });
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => const GetMaterialApp(home: StickerLibraryView()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(ads.requests, hasLength(1));
    expect(
      (tester.widget<GridView>(find.byType(GridView)).childrenDelegate as SliverChildBuilderDelegate).childCount,
      9,
    );
    ads.requests.first.complete(null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    controller.selectTab('common');
    controller.selectTab('common'); // Same tab must not count twice.
    await tester.pump();
    expect(ads.requests, hasLength(1));
    controller.selectTab('festival');
    await tester.pump();
    expect(ads.requests, hasLength(2));
    controller.selectTab('sports');
    controller.selectTab('pets');
    controller.selectTab('gta6');
    await tester.pump();
    expect(ads.requests, hasLength(2));
    ads.requests.last.complete(null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    controller.selectTab('chibi');
    controller.selectTab('common');
    await tester.pump();
    expect(ads.requests, hasLength(3));
    expect(
      (tester.widget<GridView>(find.byType(GridView)).childrenDelegate as SliverChildBuilderDelegate).childCount,
      9,
    );
    controller.selectTab('love');
    expect(controller.tab.value, 'common');
    expect(tester.takeException(), isNull);
  });
}
