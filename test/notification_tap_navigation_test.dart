import 'package:battery_customize/app/data/services/notification_service.dart';
import 'package:battery_customize/app/data/services/notification_test_batch.dart';
import 'package:battery_customize/app/data/services/recurring_reminder_service.dart';
import 'package:battery_customize/app/modules/main/controllers/main_controller.dart';
import 'package:battery_customize/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

Widget app(String initial) => GetMaterialApp(
  initialRoute: initial,
  defaultTransition: Transition.noTransition,
  getPages: [
    GetPage(
      name: Routes.splash,
      page: () => const Scaffold(body: Text('Splash')),
    ),
    GetPage(
      name: Routes.main,
      binding: BindingsBuilder(() => Get.lazyPut(MainShellController.new)),
      page: () => GetBuilder<MainShellController>(builder: (_) => const Scaffold(body: Text('Home'))),
    ),
    GetPage(
      name: Routes.category,
      page: () => Scaffold(body: Text('Collection: ${(Get.arguments as Map)['categoryId']}')),
    ),
    GetPage(
      name: Routes.editor,
      page: () => const Scaffold(body: Text('Editor')),
    ),
  ],
);

void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  testWidgets('tap during Splash waits for Home then opens collection once, skips auto paywall', (tester) async {
    await tester.pumpWidget(app(Routes.splash));
    await tester.pumpAndSettle();
    NotificationService.handleTap(NotificationService.oneHourPayload);
    await tester.pumpAndSettle();
    expect(Get.currentRoute, Routes.splash);
    Get.offAllNamed(Routes.main, arguments: {MainShellController.showAppOpenPaywallArg: true});
    await tester.pumpAndSettle();
    expect(Get.currentRoute, Routes.category);
    expect(find.text('Collection: trending'), findsOneWidget);
    Get.back();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, Routes.main);
    expect(NotificationService.handlePendingTap(), false);
  });

  testWidgets('warm notification tap from an editor opens collection via Home', (tester) async {
    await tester.pumpWidget(app(Routes.editor));
    await tester.pumpAndSettle();
    NotificationService.handleTap(NotificationService.oneHourPayload);
    await tester.pumpAndSettle();
    expect(Get.currentRoute, Routes.category);
    Get.back();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, Routes.main);
  });

  testWidgets('warm tap from Home schedules a frame and opens collection', (tester) async {
    await tester.pumpWidget(app(Routes.main));
    await tester.pumpAndSettle();
    NotificationService.handleTap(NotificationService.oneHourPayload);
    await tester.pumpAndSettle();
    expect(Get.currentRoute, Routes.category);
  });

  for (final minute in NotificationTestBatch.minutes) {
    testWidgets('temporary ${minute}m notification opens the same battery collection', (tester) async {
      await tester.pumpWidget(app(Routes.editor));
      await tester.pumpAndSettle();
      NotificationService.handleTap(NotificationTestBatch.payloadFor(minute));
      await tester.pumpAndSettle();
      expect(Get.currentRoute, Routes.category);
    });
  }

  testWidgets('recurring notification tap opens collection without completing the one-hour campaign', (tester) async {
    await tester.pumpWidget(app(Routes.editor));
    await tester.pumpAndSettle();
    NotificationService.handleTap(RecurringReminderService.payload);
    await tester.pumpAndSettle();
    expect(Get.currentRoute, Routes.category);
  });

  testWidgets('daily notification tap keeps its existing destination', (tester) async {
    await tester.pumpWidget(app(Routes.editor));
    await tester.pumpAndSettle();
    NotificationService.handleTap(NotificationService.dailyPayload);
    await tester.pumpAndSettle();
    expect(Get.currentRoute, Routes.editor);
  });
}
