import 'package:battery_customize/app/data/services/app_state_service.dart';
import 'package:battery_customize/app/data/services/paywall_preloader.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/data/services/subscription_service.dart';
import 'package:battery_customize/app/modules/main/controllers/main_controller.dart';
import 'package:battery_customize/app/modules/paywall/controllers/paywall_controller.dart';
import 'package:battery_customize/app/modules/paywall/views/paywall_screen.dart';
import 'package:battery_customize/app/modules/splash/controllers/splash_controller.dart';
import 'package:battery_customize/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Subscriptions extends SubscriptionService {
  final _offerings = PaywallPreloader<Offering>(fetch: (_) async => const Offering('test', 'test', {}, []));

  @override
  PaywallPreloader<Offering> get preloader => _offerings;

  @override
  Future<void> init() async {}

  @override
  Future<void> syncPaywallLocale() async {}
}

void main() {
  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({'language_code': 'en', 'onboarding_done': true});
    await StorageService.init();
    await RemoteConfigService.initialize(loadJson: () async => '{}');
    Get.put(AppStateService());
    Get.put<SubscriptionService>(_Subscriptions()..configured.value = true);
  });
  tearDown(Get.reset);

  Future<void> launch(WidgetTester tester, {bool fromSplash = true}) async {
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => GetMaterialApp(
          initialRoute: fromSplash ? Routes.splash : Routes.main,
          getPages: [
            GetPage(
              name: Routes.splash,
              page: () => const Scaffold(body: Text('Splash test')),
              binding: BindingsBuilder(() {
                Get.put(SplashController());
              }),
            ),
            GetPage(
              name: Routes.main,
              page: () => const Scaffold(body: Text('Home test')),
              binding: BindingsBuilder(() {
                Get.put(MainShellController());
              }),
              transition: Transition.fadeIn,
            ),
            GetPage(
              name: Routes.paywall,
              page: () => PaywallScreen(paywallBuilder: (_) => const Text('Paywall test')),
              binding: BindingsBuilder(() {
                Get.lazyPut(() => PaywallController(closeDelay: Duration.zero));
              }),
              transition: Transition.noTransition,
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
  }

  testWidgets('returning launch replaces Splash with Home before opening paywall; close reveals Home', (tester) async {
    await launch(tester);
    expect(Get.currentRoute, Routes.paywall);
    expect(find.text('Home test', skipOffstage: false), findsOneWidget);
    expect(find.text('Splash test', skipOffstage: false), findsNothing);
    await tester.tap(find.byKey(const ValueKey('paywall_close')));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, Routes.main);
    expect(find.text('Home test'), findsOneWidget);
    expect(Get.key.currentState!.canPop(), isFalse);
  });

  testWidgets('Home entered after onboarding does not open an automatic paywall', (tester) async {
    await launch(tester, fromSplash: false);
    expect(Get.currentRoute, Routes.main);
    expect(find.byType(PaywallScreen), findsNothing);
  });

  testWidgets('returning premium users stay on Home', (tester) async {
    AppStateService.to.isPremium.value = true;
    await launch(tester);
    expect(Get.currentRoute, Routes.main);
    expect(find.byType(PaywallScreen), findsNothing);
  });

  testWidgets('remote switch skips automatic paywall on returning launch', (tester) async {
    await RemoteConfigService.initialize(loadJson: () async => '{"initialFlowAds":{"paywall_app_open":false}}');
    await launch(tester);
    expect(Get.currentRoute, Routes.main);
    expect(find.byType(PaywallScreen), findsNothing);
  });
}
