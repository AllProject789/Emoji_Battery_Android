import 'package:battery_customize/app/data/mock_catalog.dart';
import 'package:battery_customize/app/data/services/app_state_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/modules/category/controllers/category_controller.dart';
import 'package:battery_customize/app/modules/category/views/category_view.dart';
import 'package:battery_customize/app/modules/editor/controllers/editor_controller.dart';
import 'package:battery_customize/app/modules/editor/views/editor_view.dart';
import 'package:battery_customize/app/routes/app_pages.dart';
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
  });
  tearDown(() => Get.reset());

  Future<EditorController> pumpEditor(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = Get.put(EditorController(), permanent: true);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => GetMaterialApp(
          initialRoute: Routes.editor,
          getPages: [
            GetPage(name: Routes.editor, page: () => const EditorView()),
            GetPage(
              name: Routes.category,
              page: () {
                Get.delete<CategoryController>(force: true); // route-scoped in the app
                Get.put(CategoryController(), permanent: true);
                return const CategoryView();
              },
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    return controller;
  }

  testWidgets('battery See more opens the details page; a pick returns to the editor and selects it', (tester) async {
    final controller = await pumpEditor(tester);
    final tab = controller.batteryTab.value;
    final target = MockCatalog.batteries(tab)[9]; // beyond the 8 tiles the editor shows
    final pending = controller.openBatteryDetails();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    final category = Get.find<CategoryController>();
    expect(category.pick, isTrue);
    expect(category.categoryId.value, tab);
    expect(find.byType(CategoryView), findsOneWidget);
    category.openItem(target);
    await pending;
    await tester.pump(const Duration(milliseconds: 900));
    expect(Get.currentRoute, Routes.editor, reason: 'Pick closes the details page and opens no second editor');
    expect(find.byType(EditorView), findsOneWidget);
    expect(controller.draft.value.batteryId, target.id);
    expect(controller.batteryTab.value, tab);
    expect(controller.batteryShowAll.value, isTrue, reason: 'the picked tile must be visible in the editor grid');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('backing out of the details page changes nothing; a pick in another category moves the tab', (
    tester,
  ) async {
    final controller = await pumpEditor(tester);
    final before = controller.draft.value;
    var pending = controller.openBatteryDetails();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    Get.back();
    await pending;
    await tester.pump(const Duration(milliseconds: 900));
    expect(controller.draft.value, before);

    final other = MockCatalog.categories.firstWhere((c) => c.id != controller.batteryTab.value);
    pending = controller.openBatteryDetails();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    final category = Get.find<CategoryController>();
    category.select(other.id);
    category.openItem(MockCatalog.batteries(other.id).first);
    await pending;
    await tester.pump(const Duration(milliseconds: 900));
    expect(controller.batteryTab.value, other.id);
    expect(controller.draft.value.batteryId, MockCatalog.batteries(other.id).first.id);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('Home-style View More (no pick) still opens the editor with the item', (tester) async {
    Get.lazyPut(() => EditorController(), fenix: true); // built when the editor first needs it, with route args
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => GetMaterialApp(
          initialRoute: Routes.category,
          getPages: [
            GetPage(name: Routes.editor, page: () => const EditorView()),
            GetPage(
              name: Routes.category,
              page: () {
                Get.delete<CategoryController>(force: true); // route-scoped in the app
                Get.put(CategoryController(), permanent: true);
                return const CategoryView();
              },
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    final category = Get.find<CategoryController>();
    expect(category.pick, isFalse);
    final item = MockCatalog.batteries(category.categoryId.value).firstWhere((i) => !AppStateService.to.isLocked(i));
    final opened = category.openItem(item);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    await opened;
    expect(Get.currentRoute, Routes.editor);
    expect(Get.find<EditorController>().draft.value.batteryId, item.id);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
  });
}
