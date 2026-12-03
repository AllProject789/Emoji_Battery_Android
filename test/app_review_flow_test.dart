import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:battery_customize/app/data/review_strings.dart';
import 'package:battery_customize/app/data/app_strings.dart';
import 'package:battery_customize/app/data/permission_strings.dart';
import 'package:battery_customize/app/data/services/app_review_service.dart';
import 'package:battery_customize/app/data/services/app_state_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/model/status_bar_config.dart';
import 'package:battery_customize/app/modules/editor/controllers/editor_controller.dart';
import 'package:battery_customize/app/modules/main/controllers/main_controller.dart';
import 'package:battery_customize/app/modules/review/rate_dialog.dart';
import 'package:battery_customize/app/routes/app_pages.dart';
import 'package:battery_customize/app/theme/app_theme.dart';
import 'package:battery_customize/app/theme/app_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeState extends AppStateService {
  bool granted = false;

  @override
  Future<void> refreshPermission() async => permissionGranted.value = granted;

  @override
  Future<void> applyConfig(StatusBarConfig next) async => config.value = next;

  @override
  void setOverlayOn(bool value) => overlayOn.value = value;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppReviewService reviews;
  late MainShellController shell;
  var requests = 0;
  bool? nativeDialogOpen;
  var available = true;
  Future<bool> Function()? availability;

  setUpAll(() async {
    if (const bool.fromEnvironment('CAPTURE_REVIEW')) {
      await (FontLoader('Baloo2')..addFont(rootBundle.load('assets/fonts/Baloo2.ttf'))).load();
      await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    }
  });

  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
    requests = 0;
    nativeDialogOpen = null;
    available = true;
    availability = null;
    shell = Get.put(MainShellController());
    reviews = Get.put(
      AppReviewService(
        isHomeVisible: () => Get.currentRoute == Routes.main && shell.tabIndex.value == MainShellController.homeTab,
        isAvailable: () => availability?.call() ?? Future.value(available),
        requestReview: () async {
          // The native review sheet must never overlap the app's invitation.
          nativeDialogOpen = Get.isDialogOpen == true;
          requests++;
        },
      ),
    );
  });

  tearDown(() {
    reviews.onClose();
    Get.reset();
  });

  Future<void> mount(WidgetTester tester, {Size size = const Size(360, 800)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('review-preview'),
        child: ScreenUtilInit(
          designSize: const Size(360, 800),
          builder: (_, _) => GetMaterialApp(
            theme: AppTheme.light(),
            debugShowCheckedModeBanner: false,
            initialRoute: Routes.main,
            routingCallback: (_) => reviews.scheduleOnHome(),
            getPages: [
              GetPage(
                name: Routes.main,
                page: () => const Scaffold(body: Text('Home')),
              ),
              GetPage(
                name: Routes.editor,
                page: () => const Scaffold(body: Text('Editor')),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> waitForHome(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();
  }

  testWidgets('fresh Home and cancelled editor do not prompt', (tester) async {
    await mount(tester);
    await waitForHome(tester);
    expect(find.byType(RateDialog), findsNothing);
    unawaited(Get.toNamed<void>(Routes.editor)!);
    await tester.pumpAndSettle();
    Get.back();
    await tester.pumpAndSettle();
    await waitForHome(tester);
    expect(StorageService.hasAppliedBattery, isFalse);
    expect(find.byType(RateDialog), findsNothing);
    expect(requests, 0);
  });

  testWidgets('successful Apply waits for Home and all other sheets to close', (tester) async {
    await mount(tester);
    unawaited(Get.toNamed<void>(Routes.editor)!);
    await tester.pumpAndSettle();
    await reviews.recordBatteryApplied();
    await waitForHome(tester);
    expect(find.byType(RateDialog), findsNothing);
    Get.back();
    unawaited(Get.bottomSheet<void>(const SizedBox(height: 150, child: Text('Hide apps'))));
    await tester.pumpAndSettle();
    await waitForHome(tester);
    expect(find.byType(RateDialog), findsNothing);
    Get.back();
    await tester.pumpAndSettle();
    await waitForHome(tester);
    expect(find.byType(RateDialog), findsOneWidget);
    expect(requests, 0);
    await tester.tap(find.text(ReviewStrings.notNow));
    await tester.pumpAndSettle();
  });

  testWidgets('editor cancellation and denied permission do not qualify, successful Apply does', (tester) async {
    final state = Get.put<AppStateService>(_FakeState()) as _FakeState;
    await mount(tester);
    unawaited(Get.toNamed<void>(Routes.editor)!);
    await tester.pumpAndSettle();
    final editor = Get.put(EditorController());
    unawaited(editor.apply());
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.unlockTitle), findsOneWidget);
    Get.back(result: false);
    await tester.pumpAndSettle();
    expect(StorageService.hasAppliedBattery, isFalse);
    // Skip the ad in this part so we can test the permission cancellation itself.
    state.isPremium.value = true;
    unawaited(editor.apply());
    await tester.pumpAndSettle();
    expect(find.text(PermissionStrings.title), findsOneWidget);
    await tester.tap(find.text(PermissionStrings.close));
    await tester.pumpAndSettle();
    expect(StorageService.hasAppliedBattery, isFalse);
    state.granted = true;
    unawaited(editor.apply());
    await tester.pumpAndSettle();
    expect(StorageService.hasAppliedBattery, isTrue);
    expect(find.byType(RateDialog), findsNothing);
    // The existing Hide Apps sheet still precedes the review invitation.
    expect(Get.isBottomSheetOpen, isTrue);
    Get.back();
    await tester.pumpAndSettle();
    await waitForHome(tester);
    expect(find.byType(RateDialog), findsOneWidget);
    await tester.tap(find.text(ReviewStrings.notNow));
    await tester.pumpAndSettle();
  });

  testWidgets('Rate now closes our dialog then requests native review once', (tester) async {
    await mount(tester);
    await reviews.recordBatteryApplied();
    await waitForHome(tester);
    expect(find.text(ReviewStrings.title), findsOneWidget);
    expect(requests, 0);
    await tester.tap(find.text(ReviewStrings.rateNow));
    await tester.pumpAndSettle();
    expect(requests, 1);
    expect(nativeDialogOpen, isFalse);
    expect(StorageService.hasShownReviewPrompt, isTrue);
    await reviews.recordBatteryApplied();
    await waitForHome(tester);
    expect(find.byType(RateDialog), findsNothing);
    expect(requests, 1);
    await StorageService.init();
    expect(StorageService.hasShownReviewPrompt, isTrue);
  });

  testWidgets('Not now and later Applies never re-open the invitation', (tester) async {
    await mount(tester);
    await reviews.recordBatteryApplied();
    await waitForHome(tester);
    await tester.tap(find.text(ReviewStrings.notNow));
    await tester.pumpAndSettle();
    await reviews.recordBatteryApplied();
    await waitForHome(tester);
    expect(find.byType(RateDialog), findsNothing);
    expect(requests, 0);
    await StorageService.init();
    reviews.scheduleOnHome();
    await waitForHome(tester);
    expect(find.byType(RateDialog), findsNothing);
  });

  testWidgets('waits for Home tab and carries a pending invitation across restart', (tester) async {
    await mount(tester);
    shell.selectTab(2);
    await reviews.recordBatteryApplied();
    await waitForHome(tester);
    expect(find.byType(RateDialog), findsNothing);
    expect(StorageService.hasShownReviewPrompt, isFalse);
    await StorageService.init();
    shell.selectTab(0);
    await waitForHome(tester);
    expect(find.byType(RateDialog), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(requests, 0);
  });

  testWidgets('unavailable native review is handled without interrupting Home', (tester) async {
    available = false;
    await mount(tester);
    await reviews.recordBatteryApplied();
    await waitForHome(tester);
    await tester.tap(find.text(ReviewStrings.rateNow));
    await tester.pumpAndSettle();
    expect(requests, 0);
    expect(find.byType(RateDialog), findsNothing);
    expect(find.text(ReviewStrings.unavailable), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaving Home while availability loads prevents native review', (tester) async {
    final response = Completer<bool>();
    availability = () => response.future;
    await mount(tester);
    await reviews.recordBatteryApplied();
    await waitForHome(tester);
    await tester.tap(find.text(ReviewStrings.rateNow));
    await tester.pumpAndSettle();
    shell.selectTab(2);
    response.complete(true);
    await tester.pumpAndSettle();
    expect(requests, 0);
  });

  testWidgets('pink dialog fits a small phone', (tester) async {
    await mount(tester, size: const Size(360, 640));
    await reviews.recordBatteryApplied();
    await waitForHome(tester);
    expect(find.text(ReviewStrings.rateNow).hitTestable(), findsOneWidget);
    expect(find.text(ReviewStrings.notNow).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    if (const bool.fromEnvironment('CAPTURE_REVIEW')) {
      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2;
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await precacheImage(const AssetImage(AppIcons.reviewStarHug), tester.element(find.byType(RateDialog)));
      });
      await tester.pumpAndSettle();
      final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('review-preview')));
      final content = tester.getRect(find.byKey(const ValueKey('rate-dialog-content')));
      await tester.runAsync(() async {
        final screenshot = await boundary.toImage(pixelRatio: 2);
        final bytes = await screenshot.toByteData(format: ui.ImageByteFormat.png);
        await File('tools/verification/rate-dialog.png').writeAsBytes(bytes!.buffer.asUint8List());
        await File('tools/verification/rate-dialog-bounds.json').writeAsString(
          jsonEncode({
            'left': content.left,
            'top': content.top,
            'width': content.width,
            'height': content.height,
            'density': 2,
          }),
        );
        screenshot.dispose();
      });
    }
    await tester.tap(find.text(ReviewStrings.notNow));
    await tester.pumpAndSettle();
  });
}
