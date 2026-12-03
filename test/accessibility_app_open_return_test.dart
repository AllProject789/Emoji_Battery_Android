import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/services/app_state_service.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/modules/how_to_enable/controllers/how_to_enable_controller.dart';
import 'package:battery_customize/app/modules/main/controllers/main_controller.dart';
import 'package:battery_customize/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _PermissionState extends AppStateService {
  bool grantOnRefresh = false;

  @override
  Future<void> refreshPermission() async => permissionGranted.value = grantOnRefresh;
}

class _ReturnAds extends AdService {
  bool appOpenEnabled = true;

  @override
  bool willShow(AdKey key) => appOpenEnabled;
}

void main() {
  late _PermissionState state;
  late _ReturnAds ads;
  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
    await RemoteConfigService.initialize();
    state = _PermissionState();
    Get.put<AppStateService>(state, permanent: true);
    ads = _ReturnAds();
    Get.put<AdService>(ads, permanent: true);
  });
  tearDown(() {
    Get.delete<AdService>(force: true);
    Get.reset();
  });

  for (final homeOnSettings in [false, true]) {
    for (final granted in [false, true]) {
      for (final adsEnabled in [false, true]) {
        testWidgets('Accessibility return respects ads (firstRun=$homeOnSettings, granted=$granted, ads=$adsEnabled)', (
          tester,
        ) async {
          await tester.pumpWidget(
            GetMaterialApp(
              initialRoute: Routes.main,
              getPages: [
                GetPage(
                  name: Routes.main,
                  page: () => const Scaffold(body: Text('Home')),
                ),
                GetPage(
                  name: Routes.welcomeBack,
                  page: () => const Scaffold(body: Text('Welcome Back')),
                ),
                GetPage(
                  name: Routes.howToEnable,
                  binding: BindingsBuilder(() {
                    Get.put<HowToEnableController>(HowToEnableController());
                  }),
                  page: () => Scaffold(
                    body: TextButton(
                      onPressed: () => Get.find<HowToEnableController>().openSettings(),
                      child: const Text('Go to settings'),
                    ),
                  ),
                ),
              ],
            ),
          );
          await tester.pumpAndSettle();
          Get.toNamed(Routes.howToEnable, arguments: {MainShellController.homeOnSettingsArg: homeOnSettings});
          await tester.pumpAndSettle();
          await tester.tap(find.text('Go to settings'));
          await tester.pumpAndSettle();
          state.grantOnRefresh = granted;
          ads.appOpenEnabled = adsEnabled;
          ads.didChangeAppLifecycleState(AppLifecycleState.paused);
          ads.didChangeAppLifecycleState(AppLifecycleState.resumed);
          await tester.pump();
          await tester.pumpAndSettle();
          expect(state.permissionGranted.value, granted);
          if (adsEnabled) {
            expect(Get.currentRoute, Routes.welcomeBack);
            Get.back<void>();
            await tester.pumpAndSettle();
          }
          // Enabling closes Apply's guide BEFORE the welcome route; it must not remain stuck underneath it.
          expect(Get.currentRoute, homeOnSettings || granted ? Routes.main : Routes.howToEnable);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        });
      }
    }
  }
}
