import 'package:battery_customize/app/Widgets/native_ad_card.dart';
import 'package:battery_customize/app/modules/permission/accessibility_permission_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  for (final height in [800.0, 640.0]) {
    testWidgets('permission description scrolls with ad and controls pinned at height $height', (tester) async {
      tester.view.physicalSize = Size(360, height);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Get.testMode = true;
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 800),
          builder: (_, _) => GetMaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) =>
                    TextButton(onPressed: showAccessibilityPermissionSheet, child: const Text('Open')),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final ad = find.byType(NativeAdCard);
      final beforeAd = tester.getRect(ad);
      final beforeAgree = tester.getRect(find.text('Agree'));
      expect(beforeAd.bottom, lessThanOrEqualTo(height));
      final description = find.byKey(const ValueKey('permission-description'));
      await tester.drag(description, const Offset(0, -180));
      await tester.pumpAndSettle();
      expect(tester.getRect(ad), beforeAd);
      expect(tester.getRect(find.text('Agree')), beforeAgree);
      final scrollable = find.descendant(of: description, matching: find.byType(Scrollable));
      expect(tester.state<ScrollableState>(scrollable).position.pixels, greaterThan(0));
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      Get.reset();
    });
  }
}
