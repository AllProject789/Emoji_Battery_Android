import 'dart:async';

import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:battery_customize/app/modules/paywall/controllers/paywall_controller.dart';
import 'package:battery_customize/app/modules/paywall/views/paywall_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

class _CloseAds extends AdService {
  int closes = 0;
  @override
  Future<void> showSubscriptionCloseInterstitial() async => closes++;
}

void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  Future<void> openPaywall(
    WidgetTester tester, {
    required int delaySeconds,
    Future<bool> Function()? waitForFrame,
  }) async {
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => GetMaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                Get.put(
                  PaywallController(
                    source: 'test',
                    waitForFrame: waitForFrame,
                    closeDelay: Duration(seconds: delaySeconds),
                  ),
                );
                await Get.to<PaywallOutcome>(
                  () => PaywallScreen(paywallBuilder: (_) => const ColoredBox(color: Colors.pink)),
                  opaque: false,
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('previous screen stays painted until native frame and close delay starts after reveal', (tester) async {
    final frame = Completer<bool>();
    await openPaywall(tester, delaySeconds: 3, waitForFrame: () => frame.future);
    final controller = Get.find<PaywallController>();
    await tester.pump(const Duration(seconds: 5));
    expect(controller.contentReady.value, isFalse);
    expect(controller.closeVisible.value, isFalse);
    expect(find.text('open'), findsOneWidget);
    final staged = tester.widget<Transform>(find.byKey(const ValueKey('paywall_content')));
    expect(staged.transform.getTranslation().x, lessThan(0));
    frame.complete(true);
    await tester.pump();
    expect(controller.contentReady.value, isTrue);
    await tester.pump(); // paint the reveal after the asynchronous native-frame callback
    expect(tester.widget<Transform>(find.byKey(const ValueKey('paywall_content'))).transform.getTranslation().x, 0);
    expect(controller.closeVisible.value, isFalse);
    await tester.pump(const Duration(seconds: 3));
    expect(controller.closeVisible.value, isTrue);
    controller.close();
    await tester.pumpAndSettle();
  });

  testWidgets('X is hidden and untappable before 3 s, back is blocked, then X appears and closes', (tester) async {
    await openPaywall(tester, delaySeconds: 3);
    final close = find.byKey(const ValueKey('paywall_close'));
    expect(find.byType(PaywallScreen), findsOneWidget);
    expect(tester.widget<AnimatedOpacity>(find.ancestor(of: close, matching: find.byType(AnimatedOpacity))).opacity, 0);

    await tester.tap(close, warnIfMissed: false);
    await tester.pump();
    expect(find.byType(PaywallScreen), findsOneWidget);

    await tester.binding.handlePopRoute(); // Android back
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(PaywallScreen), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    expect(tester.widget<AnimatedOpacity>(find.ancestor(of: close, matching: find.byType(AnimatedOpacity))).opacity, 1);
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(find.byType(PaywallScreen), findsNothing);
  });

  testWidgets('back closes once the X is visible', (tester) async {
    await openPaywall(tester, delaySeconds: 1);
    await tester.pump(const Duration(seconds: 1));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(PaywallScreen), findsNothing);
  });

  testWidgets('delay 0 shows the X immediately', (tester) async {
    await openPaywall(tester, delaySeconds: 0);
    expect(Get.find<PaywallController>().closeVisible.value, isTrue);
  });

  testWidgets('unpaid X and dashboard dismiss trigger one close ad per presentation', (tester) async {
    final ads = Get.put<AdService>(_CloseAds(), permanent: true) as _CloseAds;
    for (final dashboardDismiss in [false, true]) {
      await openPaywall(tester, delaySeconds: 0, waitForFrame: () async => true);
      final controller = Get.find<PaywallController>();
      dashboardDismiss ? controller.onDismiss() : controller.close();
      controller.close(); // duplicate callback cannot show another ad
      await tester.pumpAndSettle();
      Get.delete<PaywallController>(force: true);
    }
    expect(ads.closes, 2);
  });

  testWidgets('successful purchase closes without a subscription-close ad', (tester) async {
    final ads = Get.put<AdService>(_CloseAds(), permanent: true) as _CloseAds;
    await openPaywall(tester, delaySeconds: 0, waitForFrame: () async => true);
    Get.find<PaywallController>().onPurchaseCompleted(
      const CustomerInfo(EntitlementInfos({}, {}), {}, [], [], [], '2026-12-03', 'test', {}, '2026-12-03'),
      const StoreTransaction('transaction', 'premium', '2026-12-03'),
    );
    await tester.pumpAndSettle();
    expect(ads.closes, 0);
    expect(find.byType(PaywallScreen), findsNothing);
  });

  testWidgets('unrendered paywall failure closes without a close ad', (tester) async {
    final ads = Get.put<AdService>(_CloseAds(), permanent: true) as _CloseAds;
    await openPaywall(tester, delaySeconds: 0, waitForFrame: () async => false);
    await tester.pumpAndSettle();
    expect(ads.closes, 0);
    expect(find.byType(PaywallScreen), findsNothing);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });
}
