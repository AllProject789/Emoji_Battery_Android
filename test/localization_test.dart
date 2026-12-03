import 'package:battery_customize/app/Widgets/custom_btn.dart';
import 'package:battery_customize/app/data/app_strings.dart';
import 'package:battery_customize/app/data/home_strings.dart';
import 'package:battery_customize/app/data/icon_settings_strings.dart';
import 'package:battery_customize/app/data/language_strings.dart';
import 'package:battery_customize/app/data/mock_catalog.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/data/services/overlay_service.dart';
import 'package:battery_customize/app/model/status_bar_config.dart';
import 'package:battery_customize/app/modules/permission/accessibility_permission_sheet.dart';
import 'package:battery_customize/app/data/translations/app_translations.dart';
import 'package:battery_customize/app/modules/language/controllers/language_controller.dart';
import 'package:battery_customize/app/modules/main/widgets/main_bottom_nav.dart';
import 'package:battery_customize/app/modules/search/controllers/search_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    Get.testMode = true;
    Get.addTranslations(AppTranslations().keys);
    Get.locale = const Locale('en');
    Get.fallbackLocale = const Locale('en');
  });

  tearDown(() {
    Get.reset();
    Get.locale = const Locale('en');
  });

  test('all picker languages have complete offline translations and matching parameters', () {
    final maps = AppTranslations().keys;
    expect(maps.keys.toSet(), LanguageOption.all.map((language) => language.code).toSet());
    final english = maps['en']!;
    final parameter = RegExp(r'@[a-zA-Z]+');
    for (final entry in maps.entries) {
      expect(entry.value.keys.toSet(), english.keys.toSet(), reason: entry.key);
      for (final key in english.keys) {
        final translated = entry.value[key]!;
        expect(translated.trim(), isNotEmpty, reason: '${entry.key}: $key');
        expect(
          parameter.allMatches(translated).map((match) => match.group(0)).toSet(),
          parameter.allMatches(key).map((match) => match.group(0)).toSet(),
          reason: '${entry.key}: $key',
        );
      }
      Get.locale = Locale(entry.key);
      expect(IconSettingsStrings.show('TEST_ICON'), contains('TEST_ICON'));
      expect(IconSettingsStrings.size('TEST_ICON'), contains('TEST_ICON'));
    }
  });

  test('saved language resolves on restart and unsupported codes use English', () async {
    SharedPreferences.setMockInitialValues({'language_code': 'ar'});
    await StorageService.init();
    expect(AppTranslations.localeFor(StorageService.languageCode), const Locale('ar'));
    expect(AppTranslations.localeFor('xx'), const Locale('en'));
    expect(AppTranslations.localeFor(null), const Locale('en'));
  });

  test('translated category and alias queries find the same catalog items', () {
    Get.locale = const Locale('hi');
    final controller = TemplateSearchController();
    controller.onChanged('Cute'.tr);
    expect(
      controller.results.map((item) => item.id),
      containsAll(MockCatalog.batteries('cute').map((item) => item.id)),
    );
    controller.onChanged('Heart'.tr);
    expect(
      controller.results.map((item) => item.id),
      containsAll(MockCatalog.batteries('cute').map((item) => item.id)),
    );
    controller.onClose();
  });

  test('native payload carries translated copy without changing the applied design', () {
    Get.locale = const Locale('fr');
    const config = StatusBarConfig();
    final payload = OverlayService.buildPayload(config);
    expect(payload['locale'], 'fr');
    expect(payload['chargingLabel'], 'Charging'.tr);
    expect(payload['chargingLabel'], isNot('Charging'));
    expect(payload['config'], config.toJson());
  });

  testWidgets('translated permission sheet keeps controls visible on a short phone', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final locale in AppTranslations.supportedLocales) {
      await tester.pumpWidget(const SizedBox.shrink());
      Get.locale = locale;
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 800),
          builder: (_, _) => GetMaterialApp(
            translations: AppTranslations(),
            locale: locale,
            supportedLocales: AppTranslations.supportedLocales,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: Scaffold(
              body: TextButton(onPressed: showAccessibilityPermissionSheet, child: const Text('OPEN_TEST')),
            ),
          ),
        ),
      );
      await tester.tap(find.text('OPEN_TEST'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final agree = find.text('Agree'.tr);
      expect(agree, findsOneWidget, reason: locale.languageCode);
      expect(tester.getRect(agree).bottom, lessThan(640), reason: locale.languageCode);
      expect(tester.takeException(), isNull, reason: locale.languageCode);
      Get.back(result: false);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('confirmation persists language, refreshes existing labels and enables Arabic RTL', (tester) async {
    SharedPreferences.setMockInitialValues({'language_code': 'en', 'onboarding_done': true});
    await StorageService.init();
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => GetMaterialApp(
          translations: AppTranslations(),
          locale: const Locale('en'),
          fallbackLocale: const Locale('en'),
          supportedLocales: AppTranslations.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            body: Builder(
              builder: (_) => Column(
                children: [
                  Text(HomeStrings.navHome),
                  const ViewMorePill(),
                  TextButton(
                    onPressed: () => Get.toNamed('/language', arguments: {'fromSettings': true}),
                    child: const Text('LANGUAGE_TEST'),
                  ),
                ],
              ),
            ),
          ),
          getPages: [
            GetPage(
              name: '/language',
              page: () => const Scaffold(body: Text('LANGUAGE_PAGE_TEST')),
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('LANGUAGE_TEST'));
    await tester.pump(const Duration(seconds: 1));
    // fromSettings is read from the active route arguments, like the real picker.
    final controller = LanguageController();
    controller.select('ar');
    expect(Get.locale, const Locale('en'));
    var confirmed = false;
    final confirmation = controller.confirm().then((_) => confirmed = true);
    for (var frame = 0; frame < 15 && !confirmed; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(confirmed, isTrue);
    await confirmation;
    await tester.pump(const Duration(seconds: 1));
    expect(StorageService.languageCode, 'ar');
    expect(Get.locale, const Locale('ar'));
    expect(find.text(HomeStrings.navHome), findsOneWidget);
    expect(find.text(AppStrings.viewMore), findsOneWidget);
    expect(Directionality.of(tester.element(find.text(HomeStrings.navHome))), TextDirection.rtl);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('navigation labels fit a small phone in every supported language', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final locale in AppTranslations.supportedLocales) {
      await tester.pumpWidget(const SizedBox.shrink());
      Get.locale = locale;
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 800),
          builder: (_, _) => GetMaterialApp(
            key: ValueKey(locale),
            translations: AppTranslations(),
            locale: locale,
            supportedLocales: AppTranslations.supportedLocales,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: Scaffold(body: MainBottomNav(index: 0, onSelect: (_) {})),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(HomeStrings.navHome), findsOneWidget, reason: locale.languageCode);
      expect(tester.takeException(), isNull, reason: locale.languageCode);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
