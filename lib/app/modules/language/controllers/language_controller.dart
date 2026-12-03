import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../data/ad_keys.dart';
import '../../../data/language_strings.dart';
import '../../../data/translations/app_translations.dart';
import '../../../data/services/ad_service.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/subscription_service.dart';
import '../../../data/services/app_state_service.dart';
import '../../../data/services/overlay_service.dart';
import '../../../routes/app_pages.dart';
import '../../../data/services/analytics_service.dart';
import '../../../data/services/analytics_events.dart';

/// Select language. Applies the saved GetX locale after confirmation.
/// args: `{'fromSettings': true}` → pops back instead of going to onboarding.
class LanguageController extends GetxController {
  final languages = LanguageOption.all;
  final Set<String> _enteredRows = {};

  bool shouldAnimateRow(String code) => _enteredRows.add(code);

  /// Selected language code; null until the user picks one (first run).
  final RxnString selected = RxnString();

  /// First native shows straight away; once a language is picked it is replaced by the second one.
  final RxBool picked = false.obs;

  // Get.arguments belongs to the current route and can change during a locale
  // rebuild or another route's presentation. Keep this screen's entry mode.
  late final bool fromSettings = _readEntryMode();
  static bool _readEntryMode() {
    final args = Get.arguments;
    return args is Map && args['fromSettings'] == true;
  }

  bool _confirming = false;

  /// Tap-hand hint on the English row: ONLY on the very first run (no language chosen yet),
  /// appearing 2 s after the screen opens (lets the row's own entrance animation settle first),
  /// and hidden again after the first tap. Never from Settings, never once a language is saved.
  final RxBool showHint = false.obs;
  Timer? _hintTimer;
  bool _choosingEnglishRegion = false;
  String? _englishRegion;

  /// First launch: the language has never been chosen and the screen was not opened from Settings.
  bool get _firstRun => !fromSettings && StorageService.languageCode == null && !StorageService.onboardingDone;

  @override
  void onInit() {
    super.onInit();
    final openedFromSettings = fromSettings;
    selected.value = StorageService.languageCode;
    // Preloads only on the very first open (no language saved yet, not from Settings): the second Language
    // native, then onboarding page 1 + 2. From Settings the natives just load when they become visible.
    if (_firstRun) {
      final ads = AdService.maybe;
      ads?.preloadNative(AdKey.nativeLanguagePicked);
      ads?.preloadNative(AdKey.nativeLanguageEnglish);
      ads?.preloadNative(AdKey.nativeLanguageEnglishPicked);
      ads?.preloadNative(AdKey.nativeOb1);
      ads?.preloadNative(AdKey.nativeOb2);
    }
    if (!openedFromSettings && StorageService.languageCode == null) {
      _hintTimer = Timer(const Duration(seconds: 2), () => showHint.value = true);
    }
  }

  @override
  void onClose() {
    _hintTimer?.cancel();
    super.onClose();
  }

  void select(String code) {
    _hintTimer?.cancel();
    showHint.value = false;
    selected.value = code;
    // From Settings the ad must not change on a pick (no new request); only the first-run screen swaps to nat_lang_sel.
    if (!fromSettings) picked.value = true;
  }

  Future<void> _chooseEnglishRegion() async {
    if (_choosingEnglishRegion) return;
    _choosingEnglishRegion = true;
    try {
      final region = await Get.toNamed(Routes.languageRegion);
      if (isClosed || region is! String || !EnglishRegion.all.any((r) => r.code == region)) return;
      _englishRegion = region;
      // Finish the region pop before rebuilding the locale and replacing the language route.
      await WidgetsBinding.instance.endOfFrame;
      if (isClosed) return;
      await confirm();
    } finally {
      _choosingEnglishRegion = false;
    }
  }

  Future<void> confirm() async {
    final code = selected.value;
    if (code == null || _confirming) return;
    if (code == 'en' && !fromSettings && _englishRegion == null) {
      await _chooseEnglishRegion();
      return;
    }
    final returnToSettings = fromSettings;
    _confirming = true;
    try {
      await StorageService.setLanguageCode(code);
      if (code == 'en' && _englishRegion != null) await StorageService.setEnglishRegion(_englishRegion!);
      AnalyticsService.logEvent(
        AnalyticsEvents.languagePicked(code),
        params: {'from_settings': returnToSettings ? 1 : 0},
      );
      AnalyticsService.setUserProperty('bt_language', code);
      await Get.updateLocale(AppTranslations.localeFor(code));
      await SubscriptionService.maybe?.syncPaywallLocale();
      if (Get.isRegistered<AppStateService>()) {
        await OverlayService.applyConfig(AppStateService.to.config.value);
      }
      if (returnToSettings) {
        Get.back();
      } else {
        Get.offAllNamed(Routes.onboarding);
      }
    } finally {
      _confirming = false;
    }
  }
}
