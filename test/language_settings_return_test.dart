import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/modules/language/bindings/language_binding.dart';
import 'package:battery_customize/app/modules/language/controllers/language_controller.dart';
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
  });
  tearDown(() {
    Get.delete<LanguageController>(force: true);
    Get.reset();
    Get.locale = const Locale('en');
  });

  Future<LanguageController> open(WidgetTester tester, {required bool fromSettings}) async {
    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: Routes.main,
        getPages: [
          GetPage(
            name: Routes.main,
            page: () => const Scaffold(body: Text('Settings page')),
          ),
          GetPage(
            name: Routes.language,
            binding: LanguageBinding(),
            page: () {
              final controller = Get.find<LanguageController>();
              return Scaffold(
                body: TextButton(onPressed: controller.confirm, child: const Text('Apply language')),
              );
            },
          ),
          GetPage(
            name: Routes.onboarding,
            page: () => const Scaffold(body: Text('Onboarding page')),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    Get.toNamed(Routes.language, arguments: fromSettings ? {'fromSettings': true} : null);
    await tester.pumpAndSettle();
    return Get.find<LanguageController>();
  }

  testWidgets('Settings entry remains a Settings return after route arguments change', (tester) async {
    final controller = await open(tester, fromSettings: true);
    expect(controller.fromSettings, isTrue);
    controller.select('hi');
    // Locale rebuilds or temporary routes may replace GetX's global routing args.
    Get.routing.args = null;
    final confirmed = controller.confirm();
    await tester.pumpAndSettle();
    await confirmed;
    expect(StorageService.languageCode, 'hi');
    expect(Get.currentRoute, Routes.main);
    expect(find.text('Settings page'), findsOneWidget);
    expect(find.text('Onboarding page'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('argument change during save does not redirect Settings to onboarding', (tester) async {
    final controller = await open(tester, fromSettings: true);
    controller.select('en');
    final confirmed = controller.confirm();
    Get.routing.args = null;
    await tester.pumpAndSettle();
    await confirmed;
    expect(Get.currentRoute, Routes.main);
    expect(find.text('Settings page'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('first-run language confirmation still opens onboarding', (tester) async {
    final controller = await open(tester, fromSettings: false);
    controller.select('hi');
    final confirmed = controller.confirm();
    await tester.pumpAndSettle();
    await confirmed;
    expect(Get.currentRoute, Routes.onboarding);
    expect(find.text('Onboarding page'), findsOneWidget);
    expect(StorageService.languageCode, 'hi');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
