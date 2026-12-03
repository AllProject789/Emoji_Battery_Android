import 'dart:async';

import 'package:battery_customize/app/Widgets/custom_btn.dart';
import 'package:battery_customize/app/data/paywall_strings.dart';
import 'package:battery_customize/app/data/services/app_state_service.dart';
import 'package:battery_customize/app/data/services/paywall_preloader.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/data/services/subscription_service.dart';
import 'package:battery_customize/app/data/settings_strings.dart';
import 'package:battery_customize/app/helper/paywall_flow.dart';
import 'package:battery_customize/app/modules/main/bindings/main_binding.dart';
import 'package:battery_customize/app/modules/main/controllers/main_controller.dart';
import 'package:battery_customize/app/modules/main/views/main_view.dart';
import 'package:battery_customize/app/modules/paywall/controllers/paywall_controller.dart';
import 'package:battery_customize/app/modules/paywall/views/paywall_screen.dart';
import 'package:battery_customize/app/modules/settings/controllers/settings_controller.dart';
import 'package:battery_customize/app/modules/settings/views/settings_view.dart';
import 'package:battery_customize/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Subscriptions extends SubscriptionService {
  final pending = Completer<Offering?>();
  final images = Completer<bool>();
  late final _offerings = PaywallPreloader<Offering>(fetch: (_) => pending.future);
  @override
  PaywallPreloader<Offering> get preloader => _offerings;
  @override
  Future<void> syncPaywallLocale() async {}
  @override
  Future<bool> preparePaywallImages(Offering offering) => images.future;
}

void main() {
  late _Subscriptions subscriptions;
  late Completer<bool> rendered;
  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({'language_code': 'en', 'onboarding_done': true});
    await StorageService.init();
    Get.put(AppStateService());
  });
  tearDown(Get.reset);

  Future<void> open(WidgetTester tester) async {
    rendered = Completer<bool>();
    subscriptions = _Subscriptions()..configured.value = true;
    Get.put<SubscriptionService>(subscriptions);
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => GetMaterialApp(
          initialRoute: Routes.main,
          getPages: [
            GetPage(name: Routes.main, page: () => const MainShellView(), binding: MainShellBinding()),
            GetPage(
              name: Routes.paywall,
              opaque: false,
              page: () => PaywallScreen(paywallBuilder: (_) => const Text('Paywall ready')),
              binding: BindingsBuilder(() {
                Get.lazyPut(() => PaywallController(waitForFrame: () => rendered.future, closeDelay: Duration.zero));
              }),
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  for (final settings in [false, true]) {
    testWidgets('${settings ? 'Settings card' : 'crown'} shows inline loader while offering loads, then opens once', (
      tester,
    ) async {
      await open(tester);
      final shell = Get.find<MainShellController>();
      if (settings) {
        shell.selectTab(2);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.tap(find.text(SettingsStrings.getPremium));
      } else {
        await tester.tap(find.byWidgetPredicate((w) => w is RoundIconButton && w.track == 'premium'));
      }
      await tester.pump();
      expect(Get.currentRoute, Routes.main);
      final entry = settings
          ? find.byType(SettingsView)
          : find.byWidgetPredicate((w) => w is RoundIconButton && w.track == 'premium');
      expect(find.descendant(of: entry, matching: find.byType(CircularProgressIndicator)), findsOneWidget);
      expect(settings ? Get.find<SettingsController>().isOpeningPaywall.value : shell.isOpeningPaywall.value, isTrue);
      // Repeated calls while waiting must not push another route or clear the first caller's loader.
      if (settings) {
        Get.find<SettingsController>().openPremium();
      } else {
        shell.openPremium();
      }
      await tester.pump();
      expect(Get.currentRoute, Routes.main);
      subscriptions.pending.complete(const Offering('test', 'test', {}, []));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(Get.currentRoute, Routes.main); // offering is ready, full-resolution images are still loading
      expect(settings ? Get.find<SettingsController>().isOpeningPaywall.value : shell.isOpeningPaywall.value, isTrue);
      subscriptions.images.complete(true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(Get.currentRoute, Routes.paywall);
      expect(settings ? Get.find<SettingsController>().isOpeningPaywall.value : shell.isOpeningPaywall.value, isTrue);
      expect(Get.find<PaywallController>().contentReady.value, isFalse);
      rendered.complete(true);
      await tester.pump();
      expect(settings ? Get.find<SettingsController>().isOpeningPaywall.value : shell.isOpeningPaywall.value, isFalse);
      Get.back();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(Get.currentRoute, Routes.main);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('unavailable offering clears crown loader and keeps Home visible', (tester) async {
    await open(tester);
    final shell = Get.find<MainShellController>();
    shell.openPremium();
    await tester.pump();
    subscriptions.pending.complete(null);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(Get.currentRoute, Routes.main);
    expect(shell.isOpeningPaywall.value, isFalse);
    expect(find.text(PaywallStrings.unavailable), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(seconds: 2)); // toast's hold starts after its entrance animation
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('failed image preparation keeps Home visible and clears the entry loader', (tester) async {
    await open(tester);
    final shell = Get.find<MainShellController>();
    shell.openPremium();
    subscriptions.pending.complete(const Offering('test', 'test', {}, []));
    await tester.pump();
    expect(shell.isOpeningPaywall.value, isTrue);
    subscriptions.images.complete(false);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(Get.currentRoute, Routes.main);
    expect(shell.isOpeningPaywall.value, isFalse);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final failure in ['offering', 'images', 'render']) {
    testWidgets('automatic $failure failure leaves Home without an unavailable toast', (tester) async {
      await open(tester);
      final result = presentPaywall(source: 'app_open', auto: true);
      subscriptions.pending.complete(failure == 'offering' ? null : const Offering('test', 'test', {}, []));
      subscriptions.images.complete(failure != 'images');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      if (failure == 'render') {
        expect(Get.currentRoute, Routes.paywall);
        rendered.complete(false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(await result, isFalse);
      expect(Get.currentRoute, Routes.main);
      expect(find.text(PaywallStrings.unavailable), findsNothing);
      // Home rows fade in with a staggered delay (one row per category); let the last one finish.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('crown render failure returns Home and explains unavailable plans', (tester) async {
    await open(tester);
    Get.find<MainShellController>().openPremium();
    subscriptions.pending.complete(const Offering('test', 'test', {}, []));
    subscriptions.images.complete(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    rendered.complete(false);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(Get.currentRoute, Routes.main);
    expect(find.text(PaywallStrings.unavailable), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
