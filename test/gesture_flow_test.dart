import 'package:battery_customize/app/data/gesture_strings.dart';
import 'package:battery_customize/app/data/services/app_state_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/modules/gesture/controllers/gesture_controller.dart';
import 'package:battery_customize/app/modules/gesture/views/gesture_view.dart';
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
    Get.put(AppStateService());
    Get.put(GestureController());
  });
  tearDown(() => Get.reset());

  Future<void> openGestures(WidgetTester tester) async {
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => const GetMaterialApp(home: GestureView()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text(GestureStrings.gestures['tap']!));
    await tester.pumpAndSettle();
  }

  testWidgets('canceling the action picker keeps the saved action', (tester) async {
    await openGestures(tester);
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(StorageService.gestures.tap, 'none');
    expect(Get.find<GestureController>().config.value.tap, 'none');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Apply persists an action and toggling off preserves assignments', (tester) async {
    await openGestures(tester);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(StorageService.gestures.tap, 'home');
    expect(StorageService.gestures.down, 'notifications');
    expect(StorageService.gestures.right, 'quick_settings');
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(StorageService.gestures.enabled, isFalse);
    expect(StorageService.gestures.tap, 'home');
    expect(tester.takeException(), isNull);
  });
}
