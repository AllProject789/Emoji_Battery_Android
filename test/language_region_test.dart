import 'package:battery_customize/app/Widgets/native_ad_card.dart';
import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/modules/language/bindings/language_binding.dart';
import 'package:battery_customize/app/modules/language/bindings/language_region_binding.dart';
import 'package:battery_customize/app/modules/language/controllers/language_controller.dart';
import 'package:battery_customize/app/modules/language/controllers/language_region_controller.dart';
import 'package:battery_customize/app/modules/language/views/language_region_view.dart';
import 'package:battery_customize/app/modules/language/views/language_view.dart';
import 'package:battery_customize/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Ads extends AdService {
  final preloads = <AdKey>[];
  @override
  Future<void> preloadNative(AdKey key) async => preloads.add(key);
}

void main() {
  late _Ads ads;
  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
    ads = Get.put<AdService>(_Ads()) as _Ads;
  });
  tearDown(() => Get.reset());

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => GetMaterialApp(
          initialRoute: Routes.language,
          getPages: [
            GetPage(name: Routes.language, page: () => const LanguageView(), binding: LanguageBinding()),
            GetPage(
              name: Routes.languageRegion,
              page: () => const LanguageRegionView(),
              binding: LanguageRegionBinding(),
            ),
            GetPage(
              name: Routes.onboarding,
              page: () => const Scaffold(body: Text('Onboarding')),
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('English region has separate first/selected ads, persists choice and opens onboarding', (tester) async {
    await pump(tester);
    expect(ads.preloads, containsAll([AdKey.nativeLanguageEnglish, AdKey.nativeLanguageEnglishPicked]));
    expect(find.byIcon(Icons.check_rounded), findsNothing);
    final language = Get.find<LanguageController>();
    language.select('en');
    await tester.pump();
    expect(Get.currentRoute, Routes.language, reason: 'A row tap selects only; the corner check confirms');
    expect(language.picked.value, isTrue);
    expect(tester.widget<NativeAdCard>(find.byType(NativeAdCard)).placement, AdKey.nativeLanguagePicked);
    await tester.tap(find.byIcon(Icons.check_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(Get.currentRoute, Routes.languageRegion);
    final region = Get.find<LanguageRegionController>();
    expect(find.byIcon(Icons.check_rounded), findsNothing);
    expect(region.regions.map((r) => r.code), ['GB', 'US', 'AU', 'NZ', 'IN', 'SG', 'ZA']);
    expect(tester.widget<NativeAdCard>(find.byType(NativeAdCard)).placement, AdKey.nativeLanguageEnglish);
    region.select('ZA');
    await tester.pump();
    expect(tester.widget<NativeAdCard>(find.byType(NativeAdCard)).placement, AdKey.nativeLanguageEnglishPicked);
    expect(Get.currentRoute, Routes.languageRegion, reason: 'Region selection alone must not navigate');
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.check_rounded));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(StorageService.languageCode, 'en');
    expect(StorageService.englishRegion, 'ZA');
    expect(Get.currentRoute, Routes.onboarding);
    expect(tester.takeException(), isNull);
  });

  testWidgets('region Back preserves the language screen and does not persist a draft', (tester) async {
    await pump(tester);
    final language = Get.find<LanguageController>();
    language.select('en');
    language.confirm();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    Get.find<LanguageRegionController>().select('US');
    Get.back();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(Get.currentRoute, Routes.language);
    expect(StorageService.languageCode, isNull);
    expect(StorageService.englishRegion, isNull);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    language.select('hi');
    final confirmed = language.confirm();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await confirmed;
    expect(Get.currentRoute, Routes.onboarding);
    expect(StorageService.languageCode, 'hi');
    expect(StorageService.englishRegion, isNull);
  });

  testWidgets('region hand appears after two seconds and selection hides it', (tester) async {
    final controller = Get.put(LanguageRegionController());
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1999));
    expect(controller.showHint.value, isFalse);
    await tester.pump(const Duration(milliseconds: 1));
    expect(controller.showHint.value, isTrue);
    controller.select('SG');
    expect(controller.showHint.value, isFalse);
    expect(controller.selected.value, 'SG');
  });
}
