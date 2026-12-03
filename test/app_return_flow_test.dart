import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:battery_customize/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

// Exercise enabled Android navigation without initializing an SDK on the host.
class _ReturnAds extends AdService {
  @override
  bool willShow(AdKey key) => RemoteConfigService.shouldShowAdForKey(key.key);
}

void main() {
  late AdService ads;

  setUp(() async {
    Get.testMode = true;
    await RemoteConfigService.initialize();
    ads = _ReturnAds();
  });

  tearDown(() {
    ads.onClose();
    Get.reset();
  });

  Future<void> openHome(WidgetTester tester) async {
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
            page: () => const Scaffold(body: Text('Welcome')),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
  }

  void returnToApp() {
    ads.didChangeAppLifecycleState(AppLifecycleState.paused);
    ads.didChangeAppLifecycleState(AppLifecycleState.resumed);
  }

  testWidgets('unsupported platforms never open Welcome Back on return', (tester) async {
    ads = AdService();
    expect(AdService.supported, isFalse);
    await openHome(tester);
    returnToApp();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, Routes.main);
  });

  testWidgets('disabled app-open placement never opens Welcome Back', (tester) async {
    await RemoteConfigService.initialize(loadJson: () async => '{"initialFlowAds":{"open_ad":false}}');
    await openHome(tester);
    returnToApp();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, Routes.main);
  });

  testWidgets('every short background return opens Welcome Back', (tester) async {
    await openHome(tester);
    for (var i = 0; i < 2; i++) {
      returnToApp();
      await tester.pumpAndSettle();
      expect(Get.currentRoute, Routes.welcomeBack);
      Get.back<void>();
      await tester.pumpAndSettle();
      expect(Get.currentRoute, Routes.main);
    }
  });

  testWidgets('resume without a background pause does not open Welcome Back', (tester) async {
    await openHome(tester);
    ads.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(Get.currentRoute, Routes.main);
  });

  testWidgets('explicit return skip is consumed once, next normal return shows Welcome Back', (tester) async {
    await openHome(tester);
    ads.skipNextAppOpen();
    returnToApp();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, Routes.main);
    returnToApp();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, Routes.welcomeBack);
  });

  testWidgets('backgrounding Welcome Back does not stack another Welcome Back', (tester) async {
    await openHome(tester);
    returnToApp();
    await tester.pumpAndSettle();
    returnToApp();
    await tester.pumpAndSettle();
    Get.back<void>();
    await tester.pumpAndSettle();
    expect(Get.currentRoute, Routes.main);
  });
}
