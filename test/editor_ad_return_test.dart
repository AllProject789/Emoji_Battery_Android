import 'package:battery_customize/app/Widgets/native_ad_card.dart';
import 'package:battery_customize/app/data/mock_catalog.dart';
import 'package:battery_customize/app/data/services/app_state_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/model/status_bar_config.dart';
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

  for (final backgrounds in [false, true]) {
    for (final save in [false, true]) {
      testWidgets('editor refreshes its native after ${backgrounds ? 'backgrounds' : 'icon'} return (saved=$save)', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(360, 800);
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
                  name: backgrounds ? Routes.backgrounds : Routes.iconSettings,
                  page: () => Scaffold(
                    body: TextButton(
                      onPressed: () => Get.back(
                        result: !save
                            ? null
                            : backgrounds
                            ? MockCatalog.backgrounds.first.id
                            : controller.draft.value.copyWith(iconSizes: {StatusIcon.wifi: 22}),
                      ),
                      child: const Text('Return'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 900));
        final previousAd = tester.state(find.byType(NativeAdCard));
        expect(
          tester.widget<NativeAdCard>(find.byType(NativeAdCard)).refreshOnSelection,
          same(controller.nativeAdSelection),
        );
        final changes = <String>[];
        final worker = ever<String>(controller.nativeAdSelection, changes.add);
        final battery = controller.batteryTab.value == 'christmas' ? 'trending' : 'christmas';
        final emoji = controller.emojiTab.value == 'christmas' ? 'trending' : 'christmas';
        controller.selectBatteryTab(battery);
        controller.selectBatteryTab(battery);
        controller.selectEmojiTab(emoji);
        controller.selectEmojiTab(emoji);
        expect(changes, ['battery:$battery', 'emoji:$emoji']);
        worker.dispose();
        final pending = backgrounds ? controller.openBackgrounds() : controller.openIcon(StatusIcon.wifi);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 900));
        await tester.tap(find.text('Return'));
        await pending;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 900));
        expect(controller.nativeAdRevision.value, 1);
        expect(tester.state(find.byType(NativeAdCard)), isNot(same(previousAd)));
        if (save && backgrounds) expect(controller.draft.value.backgroundId, MockCatalog.backgrounds.first.id);
        if (save && !backgrounds) expect(controller.draft.value.iconSizeOf(StatusIcon.wifi), 22);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
