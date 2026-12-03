import 'package:battery_customize/app/data/how_to_strings.dart';
import 'package:battery_customize/app/Widgets/app_image.dart';
import 'package:battery_customize/app/theme/app_icons.dart';
import 'package:battery_customize/app/data/services/app_state_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/modules/how_to_enable/controllers/how_to_enable_controller.dart';
import 'package:battery_customize/app/modules/how_to_enable/views/how_to_enable_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('enable guide places one app icon inside step 2 with hand on its right', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
    Get.put(AppStateService());
    Get.put(HowToEnableController());
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => const GetMaterialApp(home: HowToEnableView()),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(HowToStrings.title), findsOneWidget);
    expect(find.textContaining('Downloaded Apps', findRichText: true), findsWidgets);
    await tester.pump(const Duration(seconds: 1));
    final button = find.text(HowToStrings.goToSetting);
    final before = tester.getRect(button);
    final stepIcons = find.byWidgetPredicate((widget) => widget is AppImage && widget.path == AppIcons.appIcon);
    expect(find.byKey(const ValueKey('how-to-step-icon-1')), findsNothing);
    expect(find.byKey(const ValueKey('how-to-step-icon-2')), findsNothing);
    expect(stepIcons, findsOneWidget);
    final icon = find.byKey(const ValueKey('how-to-service-icon'));
    final hand = find.byKey(const ValueKey('how-to-service-hand'));
    expect(tester.widget<AppImage>(icon).path, AppIcons.appIcon);
    expect(tester.getCenter(icon).dx, lessThan(tester.getCenter(hand).dx));
    expect(find.text('How to enable'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -1200));
    await tester.pump(const Duration(seconds: 1));
    await tester.drag(find.byType(ListView), const Offset(0, -800));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(HowToStrings.step3), findsOneWidget);
    expect(find.byKey(const ValueKey('how-to-step-icon-3')), findsNothing);
    expect(find.textContaining('4. Click', findRichText: true), findsNothing);
    expect(find.text('Allow'), findsNothing);
    expect(tester.getRect(button), before);
    // Step 3 is a still picture: switch already On, hand pressing it, nothing animates.
    expect(find.text(HowToStrings.on), findsOneWidget);
    expect(find.byType(Switch), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    Get.reset();
  });
}
