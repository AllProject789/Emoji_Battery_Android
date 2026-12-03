import 'package:battery_customize/app/Widgets/native_ad_card.dart';
import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/island_strings.dart';
import 'package:battery_customize/app/data/services/app_state_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/modules/island/controllers/island_controller.dart';
import 'package:battery_customize/app/modules/island/views/island_sheets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
    Get.put(AppStateService(), permanent: true);
    Get.put(IslandController(), permanent: true);
  });
  tearDown(() => Get.reset());

  final sheets = {
    'Setting': showIslandSettingSheet,
    'Island': showIslandTypesSheet,
    'Position': showIslandPositionSheet,
  };

  for (final height in [640.0, 800.0]) {
    for (final entry in sheets.entries) {
      testWidgets('${entry.key} sheet keeps Done and Home-style ad visible at height $height', (tester) async {
        tester.view.physicalSize = Size(360, height);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(360, 800),
            builder: (_, _) => GetMaterialApp(
              home: Scaffold(
                body: TextButton(onPressed: () => entry.value(Get.find<IslandController>()), child: const Text('Open')),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        final adFinder = find.byType(NativeAdCard);
        final doneFinder = find.text(IslandStrings.done);
        final ad = tester.widget<NativeAdCard>(adFinder);
        expect(ad.placement.nativeStyle, AdKey.nativeHome.nativeStyle);
        final adBounds = tester.getRect(adFinder);
        final doneBounds = tester.getRect(doneFinder);
        expect(adBounds.top, greaterThan(doneBounds.bottom));
        expect(adBounds.bottom, lessThanOrEqualTo(height));
        await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -150));
        await tester.pumpAndSettle();
        expect(tester.getRect(adFinder), adBounds);
        expect(tester.getRect(doneFinder), doneBounds);
        expect(tester.takeException(), isNull);
        await tester.tap(doneFinder);
        await tester.pumpAndSettle();
        expect(adFinder, findsNothing);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
