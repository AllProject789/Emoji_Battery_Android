import 'dart:async';

import 'package:flutter/animation.dart';
import 'package:get/get.dart';

import '../../../data/ad_keys.dart';
import '../../../data/services/ad_service.dart';
import '../../../data/services/app_state_service.dart';
import '../../../data/services/launch_shortcut.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/subscription_service.dart';
import '../../../routes/app_pages.dart';
import '../../main/controllers/main_controller.dart';

/// Fills the splash loader once, then routes to the first-run flow.
class SplashController extends GetxController with GetSingleTickerProviderStateMixin {
  /// Minimum splash duration; a pending purchase check keeps the loading animation visible.
  static const _loaderDuration = Duration(milliseconds: 2000);

  late final AnimationController progress;
  Timer? _navigationTimer;
  Future<void>? _startup;
  Future<void>? _nextNativePreload;
  final adsStarted = false.obs;

  bool get showAdNotice => adsStarted.value && !AppStateService.to.isPremium.value;

  @override
  void onInit() {
    super.onInit();
    progress = AnimationController(vsync: this, duration: _loaderDuration);
  }

  @override
  void onReady() {
    super.onReady();
    _startup = _checkPurchaseThenStartAds();
    progress.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        // Tiny beat so the full bar is seen, then finish startup and navigate.
        _navigationTimer = Timer(const Duration(milliseconds: 120), _goNext);
      }
    });
    progress.forward();
  }

  Future<void> _checkPurchaseThenStartAds() async {
    await SubscriptionService.maybe?.init();
    if (isClosed || AppStateService.to.isPremium.value) return;
    adsStarted.value = true;
    final ads = AdService.maybe;
    if (ads != null) unawaited(_startAdsAndPreload(ads));
  }

  Future<void> _startAdsAndPreload(AdService ads) async {
    await ads.init();
    if (isClosed || AppStateService.to.isPremium.value) return;
    await _preloadNextNative(ads);
  }

  /// Uninstall shortcut: no ad preload at all for that flow (its screens load their own native when shown).
  Future<void> _preloadNextNative(AdService ads) => _nextNativePreload ??= LaunchShortcut.pendingUninstall
      ? Future.value()
      : ads.preloadNative(
          StorageService.languageCode == null
              ? AdKey.nativeLanguage
              : !StorageService.onboardingDone
              ? AdKey.nativeOb1
              : AdKey.nativeHome,
        );

  Future<void> _goNext() async {
    await _startup;
    if (isClosed) return;
    final ads = AppStateService.to.isPremium.value ? null : AdService.maybe;
    // Splash interstitial: waits up to `int_spl_wait` s (remote config, default 10) for the SDK + ad, never longer.
    await ads?.showSplashInterstitial();
    // Normally already loading/cached from SDK startup. Fallback if SDK startup was unusually slow.
    if (ads != null) unawaited(_preloadNextNative(ads));
    if (LaunchShortcut.takePendingUninstall()) {
      // Launcher "Uninstall" shortcut: Sorry screen (its buttons → paywall → Home), for every user.
      Get.offAllNamed(Routes.uninstall);
    } else if (StorageService.languageCode == null) {
      // First open only: the Language screen's first native (Language's own preloads follow from there).
      Get.offAllNamed(Routes.language);
    } else if (!StorageService.onboardingDone) {
      Get.offAllNamed(Routes.onboarding);
    } else {
      // Home must replace Splash BEFORE the paywall is pushed, so closing it can only reveal Home.
      // Onboarding opens Main separately without this argument: no auto paywall in the first session.
      Get.offAllNamed(Routes.main, arguments: {MainShellController.showAppOpenPaywallArg: true});
    }
  }

  @override
  void onClose() {
    _navigationTimer?.cancel();
    progress.dispose();
    super.onClose();
  }
}
