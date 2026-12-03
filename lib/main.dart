import 'dart:async';
import 'dart:io' show Platform;

import 'package:clarity_flutter/clarity_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'app/data/app_strings.dart';
import 'app/Widgets/native_ad_card.dart';
import 'app/Widgets/ad_loading_warmup.dart';
import 'app/data/translations/app_translations.dart';
import 'app/data/asset_index.dart';
import 'app/data/services/ad_service.dart';
import 'app/data/services/launch_shortcut.dart';
import 'app/data/services/adjust_events_service.dart';
// import 'app/data/services/event_verification.dart'; // TEMP verification (see call below)
import 'app/data/services/facebook_events_service.dart';
import 'app/data/services/analytics_service.dart';
import 'app/data/services/app_state_service.dart';
import 'app/data/services/crashlytics_service.dart';
import 'app/data/services/screen_analytics_observer.dart';
import 'app/data/services/tap_analytics.dart';
import 'app/data/services/app_review_service.dart';
import 'app/data/services/notification_service.dart';
import 'app/data/services/remote_config_service.dart';
import 'app/data/services/storage_service.dart';
import 'app/data/services/subscription_service.dart';
import 'app/modules/main/controllers/main_controller.dart';
import 'app/routes/app_pages.dart';
import 'app/theme/app_theme.dart';

const _systemUi = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.white,
  systemNavigationBarDividerColor: Colors.white,
  systemNavigationBarIconBrightness: Brightness.dark,
);

const _clarityProjectId = 'zh2mp64uid';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Hide diagnostic native/banner placeholders in distributed builds.
  NativeAdCard.showPlaceholders = false;
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(_systemUi);
  await StorageService.init();
  // Firebase must never block or crash startup (bad config / no network).
  try {
    await Firebase.initializeApp();
    await CrashlyticsService.initialize();
    await AnalyticsService.initialize();
    TapAnalytics.install();
  } catch (_) {}
  Get.addTranslations(AppTranslations().keys);
  Get.locale = AppTranslations.localeFor(StorageService.languageCode);
  Get.fallbackLocale = const Locale('en');
  await AssetIndex.init(); // drop-in sticker / pet folders
  await RemoteConfigService.initialize(); // bundled defaults are available even offline
  await RemoteConfigService.connect(); // splash can render; AdService awaits the initial fetch before SDK startup
  // Native recurring inactivity reminder: bounded + fail-soft. Scheduling is idempotent and never shows the permission prompt
  // (that comes from Home's first load, see MainShellController).
  try {
    await NotificationService.init();
    unawaited(NotificationService.configureRecurringReminder());
  } catch (_) {}
  Get.put(AppStateService(), permanent: true);
  Get.put(
    AppReviewService(
      isHomeVisible: () =>
          Get.currentRoute == Routes.main &&
          Get.isRegistered<MainShellController>() &&
          Get.find<MainShellController>().tabIndex.value == MainShellController.homeTab,
    ),
    permanent: true,
  );
  Get.put(AdService(), permanent: true);
  Get.put(SubscriptionService(), permanent: true); // RevenueCat starts on the splash (non-blocking)
  // Ads start on the splash (SplashController.onReady): consent → SDK → preload, never blocks startup.

  // Adjust (sync, fail-soft) and Facebook (fire-and-forget) start here; both print `[Adjust]`/`[Facebook]` lines.
  AdjustEventsService.initialize();
  // TEMP: direct call so Facebook / Firebase / Adjust events can be verified. Remove afterwards.
  // Future<void>.delayed(const Duration(seconds: 6), () => EventVerification.sendAll(trialOnly: true));
  FacebookEventsService.initialize();

  await LaunchShortcut.init(); // launcher shortcut (Uninstall) → flow after the splash

  final app = ScreenUtilInit(
    // Target app screenshots are 360x800 dp.
    designSize: const Size(360, 800),
    minTextAdapt: true,
    builder: (context, child) {
      return GetMaterialApp(
        title: AppStrings.appName,
        translations: AppTranslations(),
        locale: AppTranslations.localeFor(StorageService.languageCode),
        fallbackLocale: const Locale('en'),
        supportedLocales: AppTranslations.supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        initialRoute: AppPages.initial,
        getPages: AppPages.routes,
        unknownRoute: AppPages.unknown,
        navigatorObservers: [ScreenAnalyticsObserver()],
        routingCallback: (_) => AppReviewService.maybe?.scheduleOnHome(),
        defaultTransition: Transition.cupertino,
        // Keeps the white navigation bar (dark icons) on every route.
        builder: (context, child) => AdLoadingWarmup(
          child: AnnotatedRegion<SystemUiOverlayStyle>(value: _systemUi, child: child ?? const SizedBox.shrink()),
        ),
      );
    },
  );
  // Clarity must wrap the whole app (Android only).
  debugPrint('[Clarity] ${Platform.isAndroid ? 'enabled projectId=$_clarityProjectId' : 'skipped (not Android)'}');
  runApp(
    Platform.isAndroid
        ? ClarityWidget(
            app: app,
            clarityConfig: ClarityConfig(projectId: _clarityProjectId),
          )
        : app,
  );
}
