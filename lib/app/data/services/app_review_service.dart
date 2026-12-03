import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:in_app_review/in_app_review.dart';

import '../../helper/app_toast.dart';
import '../../modules/review/rate_dialog.dart';
import '../../theme/app_colors.dart';
import '../review_strings.dart';
import 'ad_service.dart';
import 'storage_service.dart';
import 'analytics_service.dart';
import 'analytics_events.dart';

/// One automatic invitation after the first successful battery Apply, on Home.
/// Google Play owns the native sheet and may suppress it (quota / install source).
class AppReviewService extends GetxService with WidgetsBindingObserver {
  AppReviewService({
    required bool Function() isHomeVisible,
    Future<bool> Function()? isAvailable,
    Future<void> Function()? requestReview,
  }) : _isHomeVisible = isHomeVisible,
       _isAvailable = isAvailable ?? InAppReview.instance.isAvailable,
       _requestReview = requestReview ?? InAppReview.instance.requestReview;

  static AppReviewService? get maybe => Get.isRegistered<AppReviewService>() ? Get.find<AppReviewService>() : null;

  final bool Function() _isHomeVisible;
  final Future<bool> Function() _isAvailable;
  final Future<void> Function() _requestReview;
  Timer? _homeTimer;
  bool _showing = false;

  bool get _homeReady =>
      !isClosed &&
      _isHomeVisible() &&
      Get.isDialogOpen != true &&
      Get.isBottomSheetOpen != true &&
      AdService.maybe?.showingFullScreen != true &&
      (WidgetsBinding.instance.lifecycleState == null ||
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed);

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
  }

  /// Call only once Apply has completed, including accessibility permission.
  Future<void> recordBatteryApplied() async {
    if (!StorageService.hasAppliedBattery) await StorageService.setHasAppliedBattery();
    scheduleOnHome();
  }

  /// Navigation, tab changes and resume all re-check eligibility after settling.
  void scheduleOnHome() {
    _homeTimer?.cancel();
    if (isClosed || _showing || !StorageService.hasAppliedBattery || StorageService.hasShownReviewPrompt) return;
    // Let the return transition and the Apply success toast finish first.
    _homeTimer = Timer(const Duration(milliseconds: 2200), () => unawaited(_showOnHome()));
  }

  Future<void> _showOnHome() async {
    if (!_homeReady || _showing || StorageService.hasShownReviewPrompt) return;
    _showing = true;
    try {
      AnalyticsService.logEvent(AnalyticsEvents.reviewShown);
      final decision = showRateDialog();
      // Save only once the invitation has opened. Dismissal must not prompt again.
      await StorageService.setHasShownReviewPrompt();
      final rateNow = await decision;
      AnalyticsService.logEvent(rateNow ? AnalyticsEvents.reviewRateNow : AnalyticsEvents.reviewNotNow);
      if (!rateNow) return;
      // The app's dialog must be completely gone before presenting Google's UI.
      await Future<void>.delayed(AppMotion.fast);
      if (!_homeReady) return;
      await requestNativeReview();
    } finally {
      _showing = false;
    }
  }

  /// The explicit Rate now button never depends on a local star selection.
  Future<void> requestNativeReview() async {
    try {
      if (await _isAvailable()) {
        if (!_homeReady) return;
        AdService.maybe?.skipNextAppOpen();
        await _requestReview();
      } else {
        showAppToast(ReviewStrings.unavailable, success: false);
      }
    } catch (e) {
      debugPrint('In-app review unavailable: $e');
      showAppToast(ReviewStrings.unavailable, success: false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      scheduleOnHome();
    } else {
      _homeTimer?.cancel();
    }
  }

  @override
  void onClose() {
    _homeTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}
