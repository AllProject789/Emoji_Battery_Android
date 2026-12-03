import 'package:battery_customize/app/Widgets/custom_btn.dart';
import 'package:battery_customize/app/data/asset_index.dart';
import 'package:battery_customize/app/data/services/app_state_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/modules/sticker/controllers/sticker_controller.dart';
import 'package:battery_customize/app/modules/sticker/views/sticker_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final height in [640.0, 800.0]) {
    testWidgets('Sticker actions visible on entry and stay inside scrolling content at height $height', (tester) async {
      Get.testMode = true;
      SharedPreferences.setMockInitialValues({});
      await StorageService.init();
      await AssetIndex.init();
      Get.put(AppStateService());
      Get.put(StickerController());
      tester.view.physicalSize = Size(360, height);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        Get.reset();
      });
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 800),
          builder: (_, _) => const GetMaterialApp(home: StickerView()),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      final cancel = find.byType(AppOutlinedButton);
      final save = find.byType(AppGradientButton);
      expect(cancel.hitTestable(), findsOneWidget);
      expect(save.hitTestable(), findsOneWidget);
      final before = tester.getRect(save);
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 180));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getRect(save).top, greaterThan(before.top));
      expect(find.ancestor(of: save, matching: find.byType(SingleChildScrollView)), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }
}
