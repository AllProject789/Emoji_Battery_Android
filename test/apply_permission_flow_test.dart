import 'package:battery_customize/app/data/permission_strings.dart';
import 'package:battery_customize/app/data/how_to_strings.dart';
import 'package:battery_customize/app/modules/how_to_enable/controllers/how_to_enable_controller.dart';
import 'package:battery_customize/app/modules/how_to_enable/views/how_to_enable_view.dart';
import 'package:battery_customize/app/data/services/app_state_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/model/status_bar_config.dart';
import 'package:battery_customize/app/modules/main/bindings/main_binding.dart';
import 'package:battery_customize/app/modules/main/controllers/main_controller.dart';
import 'package:battery_customize/app/data/app_strings.dart';
import 'package:battery_customize/app/modules/main/views/main_view.dart';
import 'package:battery_customize/app/modules/permission/apply_status_bar_config.dart';
import 'package:battery_customize/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeState extends AppStateService {
  bool granted = false;
  final saved = <StatusBarConfig>[];
  @override
  Future<void> refreshPermission() async {
    permissionGranted.value = granted;
  }

  @override
  Future<void> applyConfig(StatusBarConfig next) async {
    config.value = next;
    saved.add(next);
    await StorageService.setStatusBarConfig(next);
  }

  @override
  void setOverlayOn(bool value) => overlayOn.value = value;
}

/// Home has looping Lottie arrows → pumpAndSettle never returns; pump twice (build, then animate).
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 900));
}

void main() {
  late _FakeState state;
  const next = StatusBarConfig(batteryId: 'battery_cute_02');
  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
    state = _FakeState();
    Get.put<AppStateService>(state);
  });
  tearDown(() => Get.reset());

  void portrait(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// Every Apply first shows the Unlock sheet; [watchAd] taps "Get it Free" (mock ad loader) to continue.
  Future<void> openApply(WidgetTester tester, ValueChanged<bool> result, {bool watchAd = true}) async {
    portrait(tester);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => GetMaterialApp(
          initialRoute: '/test-editor',
          getPages: [
            GetPage(
              name: '/test-editor',
              page: () => Scaffold(
                body: TextButton(
                  onPressed: () async => result(await applyStatusBarConfig(next)),
                  child: const Text('Apply test'),
                ),
              ),
            ),
            GetPage(
              name: Routes.howToEnable,
              page: () => const Scaffold(body: Text('Permission guide test')),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply test'));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.unlockTitle), findsOneWidget);
    if (!watchAd) return;
    await tester.tap(find.text(AppStrings.getItFree));
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();
  }

  testWidgets('Home shows Start only without permission, without opening permission automatically', (tester) async {
    portrait(tester);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => GetMaterialApp(
          initialRoute: Routes.main,
          getPages: [
            GetPage(name: Routes.main, page: () => const MainShellView(), binding: MainShellBinding()),
            GetPage(
              name: Routes.howToEnable,
              page: () => const Scaffold(body: Text('Permission guide test')),
            ),
          ],
        ),
      ),
    );
    await settle(tester);
    expect(Get.isBottomSheetOpen, isNot(true));
    expect(find.text(PermissionStrings.title), findsNothing);
    expect(find.text(AppStrings.enableToBegin), findsOneWidget);
    final shell = Get.find<MainShellController>();
    shell.selectTab(2);
    await settle(tester);
    shell.selectTab(0);
    await settle(tester);
    state.granted = true;
    await state.refreshPermission();
    await settle(tester);
    expect(find.text(AppStrings.enableToBegin), findsNothing);
    state.granted = false;
    await state.refreshPermission();
    await settle(tester);
    expect(find.text(AppStrings.enableToBegin), findsOneWidget);
    await tester.tap(find.text(AppStrings.start));
    await settle(tester);
    expect(find.text(PermissionStrings.title), findsOneWidget);
    await tester.tap(find.text(PermissionStrings.close));
    await settle(tester);
    expect(find.text(AppStrings.enableToBegin), findsOneWidget);
    // Start follows consent into the same guide, without applying a design.
    await tester.tap(find.text(AppStrings.start));
    await settle(tester);
    await tester.tap(find.text(PermissionStrings.agreeTerms));
    await settle(tester);
    await tester.tap(find.text(PermissionStrings.agree));
    await settle(tester);
    await tester.pump(const Duration(seconds: 1)); // the guide starts 1 s after the sheet closes
    await settle(tester);
    expect(find.text('Permission guide test'), findsOneWidget);
    state.granted = true;
    Get.back();
    await settle(tester);
    expect(find.text(AppStrings.enableToBegin), findsNothing);
    expect(state.saved, isEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  Future<void> finishOnboarding(WidgetTester tester) async {
    portrait(tester);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => GetMaterialApp(
          initialRoute: '/test-onboarding',
          getPages: [
            GetPage(
              name: '/test-onboarding',
              page: () => const Scaffold(body: Text('onboarding')),
            ),
            GetPage(name: Routes.main, page: () => const MainShellView(), binding: MainShellBinding()),
          ],
        ),
      ),
    );
    await tester.pump();
    // Exactly what OnboardingController.finish() does on a first launch.
    Get.offAllNamed(Routes.main, arguments: {MainShellController.askAccessibilityArg: true});
    await settle(tester);
    // The sheet opens 2 s after Home appears.
    await tester.pump(MainShellController.askAccessibilityDelay);
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets('first launch: Home opens with the Accessibility sheet already showing', (tester) async {
    await finishOnboarding(tester);
    expect(find.text(PermissionStrings.title), findsOneWidget);
    // Closing it leaves Home's Start card as the way back in.
    await tester.tap(find.text(PermissionStrings.close));
    await settle(tester);
    expect(find.text(PermissionStrings.title), findsNothing);
    expect(find.text(AppStrings.enableToBegin), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  /// First-run flow with the REAL guide screen registered, to check what happens after Agree / Go to setting.
  Future<void> firstRunWithGuide(WidgetTester tester) async {
    portrait(tester);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => GetMaterialApp(
          initialRoute: '/test-onboarding',
          getPages: [
            GetPage(
              name: '/test-onboarding',
              page: () => const Scaffold(body: Text('onboarding')),
            ),
            GetPage(name: Routes.main, page: () => const MainShellView(), binding: MainShellBinding()),
            GetPage(
              name: Routes.howToEnable,
              page: () => const HowToEnableView(),
              binding: BindingsBuilder(() => Get.lazyPut<HowToEnableController>(() => HowToEnableController())),
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    Get.offAllNamed(Routes.main, arguments: {MainShellController.askAccessibilityArg: true});
    await settle(tester);
    await tester.pump(MainShellController.askAccessibilityDelay);
    await tester.pump(const Duration(milliseconds: 600));
  }

  /// The route transition under test is slow to come on-stage; step the clock until the guide is visible.
  Future<void> waitForGuide(WidgetTester tester) async {
    for (var i = 0; i < 20 && find.text(HowToStrings.title).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  testWidgets('first launch: Agree closes the sheet, Home waits 1 s, then the guide opens', (tester) async {
    await firstRunWithGuide(tester);
    await tester.tap(find.text(PermissionStrings.agreeTerms));
    await settle(tester);
    await tester.tap(find.text(PermissionStrings.agree));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900)); // sheet closed ~0.3 s ago… and well under the 1 s wait
    expect(find.text(PermissionStrings.title), findsNothing);
    expect(find.text(HowToStrings.title), findsNothing, reason: 'Home stays up ~1 s before the guide');
    await waitForGuide(tester);
    expect(find.text(HowToStrings.title), findsOneWidget);
    // Go to setting → the guide leaves, so coming back from Settings shows Home.
    await tester.tap(find.text(HowToStrings.goToSetting));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text(HowToStrings.title), findsNothing);
    expect(Get.currentRoute, Routes.main);
    expect(find.text(AppStrings.enableToBegin), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Home Start (not first run): Go to setting keeps the guide open', (tester) async {
    await firstRunWithGuide(tester);
    await tester.tap(find.text(PermissionStrings.close));
    await settle(tester);
    await tester.tap(find.text(AppStrings.start));
    await settle(tester);
    await tester.tap(find.text(PermissionStrings.agreeTerms));
    await settle(tester);
    await tester.tap(find.text(PermissionStrings.agree));
    await tester.pump();
    await waitForGuide(tester);
    expect(find.text(HowToStrings.title), findsOneWidget);
    await tester.tap(find.text(HowToStrings.goToSetting));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text(HowToStrings.title), findsOneWidget, reason: 'Apply-style guide waits for the grant');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('first launch with permission already granted shows no sheet', (tester) async {
    state.granted = true;
    await finishOnboarding(tester);
    expect(find.text(PermissionStrings.title), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5)); // let any Home timer fire before teardown
  });

  testWidgets('dismissing the Apply sheet cancels before anything is applied', (tester) async {
    bool? result;
    state.granted = true;
    await openApply(tester, (value) => result = value, watchAd: false);
    expect(result, isNull);
    Get.back(result: false);
    await tester.pumpAndSettle();
    expect(result, isFalse);
    expect(state.saved, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Apply with missing permission can be cancelled without changing design', (tester) async {
    bool? result;
    await openApply(tester, (value) => result = value);
    expect(find.text(PermissionStrings.title), findsOneWidget);
    expect(result, isNull);
    expect(state.saved, isEmpty);
    await tester.tap(find.text(PermissionStrings.close));
    await tester.pumpAndSettle();
    expect(result, isFalse);
    expect(state.saved, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('consent stages design and waits for grant before reporting applied', (tester) async {
    bool? result;
    state.overlayOn.value = false;
    await openApply(tester, (value) => result = value);
    await tester.tap(find.text(PermissionStrings.agreeTerms));
    await tester.pumpAndSettle();
    await tester.tap(find.text(PermissionStrings.agree));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1)); // the guide starts 1 s after the sheet closes
    await tester.pumpAndSettle();
    expect(find.text('Permission guide test'), findsOneWidget);
    expect(StorageService.statusBarConfig, next);
    expect(state.overlayOn.value, isTrue);
    expect(result, isNull);
    state.granted = true;
    Get.back();
    await tester.pumpAndSettle();
    expect(result, isTrue);
    expect(state.permissionGranted.value, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('granted Apply bypasses permission UI and enables overlay', (tester) async {
    bool? result;
    state.granted = true;
    state.overlayOn.value = false;
    await openApply(tester, (value) => result = value);
    expect(result, isTrue);
    expect(find.text(PermissionStrings.title), findsNothing);
    expect(state.saved.single, next);
    expect(state.overlayOn.value, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
