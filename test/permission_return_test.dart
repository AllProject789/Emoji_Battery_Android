import 'package:battery_customize/app/data/services/app_state_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/modules/how_to_enable/controllers/how_to_enable_controller.dart';
import 'package:battery_customize/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
    Get.put(AppStateService());
  });
  tearDown(() => Get.reset());

  for (final granted in [false, true]) {
    testWidgets('return from settings with permission=$granted closes guide only when enabled', (tester) async {
      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: Routes.main,
          getPages: [
            GetPage(
              name: Routes.main,
              page: () => const Scaffold(body: Text('Home test')),
            ),
            GetPage(
              name: Routes.howToEnable,
              binding: BindingsBuilder(() {
                Get.put(HowToEnableController());
              }),
              page: () => const Scaffold(body: Text('Guide test')),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      Get.toNamed(Routes.howToEnable);
      await tester.pumpAndSettle();
      AppStateService.to.permissionGranted.value = granted;
      await tester.pumpAndSettle();
      expect(find.text(granted ? 'Home test' : 'Guide test'), findsOneWidget);
      expect(Get.currentRoute, granted ? Routes.main : Routes.howToEnable);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });
  }
}
