import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:get/get.dart';

import '../../../data/services/app_state_service.dart';
import '../../../data/services/app_review_service.dart';
import '../../../data/services/notification_service.dart';
import '../../../data/services/remote_config_service.dart';
import '../../permission/accessibility_permission_sheet.dart';
import '../../../data/paywall_placements.dart';
import '../../../helper/paywall_flow.dart';
import '../../../routes/app_pages.dart';
import '../widgets/exit_sheet.dart';
import '../../../data/services/screen_analytics_observer.dart';

/// Shell state: selected tab + header actions + back handling.
class MainShellController extends GetxController {
  static const homeTab = 0;

  /// `Get.offAllNamed(Routes.main, arguments: {askAccessibilityArg: true})` — set by onboarding's
  /// finish so a first-time user gets the Accessibility sheet [askAccessibilityDelay] after reaching Home.
  static const askAccessibilityArg = 'askAccessibility';
  static const showAppOpenPaywallArg = 'showAppOpenPaywall';
  static const askAccessibilityDelay = Duration(seconds: 2);

  /// First-run flow: after the user agrees and the sheet has closed, Home stays visible this long before the
  /// How-to-enable guide opens.
  static const guideDelay = Duration(seconds: 1);

  /// Argument for [Routes.howToEnable] on the first-run flow: "Go to setting" sends the user to Android
  /// Accessibility settings AND leaves the guide, so Home is what they see when they come back.
  static const homeOnSettingsArg = 'homeOnSettings';

  static const _tabNames = ['HOME', 'CUSTOMIZE', 'SETTING'];

  /// For a tab's `NativeAdCard.refreshOnTab`: null when the shell is not there (a tab built on its own).
  static (RxInt, int)? tabRefresh(int tab) =>
      Get.isRegistered<MainShellController>() ? (Get.find<MainShellController>().tabIndex, tab) : null;

  final RxInt tabIndex = homeTab.obs;

  /// How many times the Home tab has been shown this session (1 = the first visit). Home's ad flow depends on it:
  /// only the first visit preloads an ad on scroll; later visits load each slot when it comes into view.
  int homeVisits = 1;
  final RxBool isOpeningPaywall = false.obs;
  bool _startingService = false;
  bool _confirmingExit = false;

  @override
  void onInit() {
    super.onInit();
    ScreenAnalyticsObserver.setTab(_tabNames[tabIndex.value]);
    ever(tabIndex, (i) => ScreenAnalyticsObserver.setTab(_tabNames[i]));
    ever<int>(tabIndex, (i) {
      if (i == homeTab) homeVisits++;
    });
  }

  @override
  void onReady() {
    super.onReady();
    unawaited(NotificationService.startTestReminderIfReady());
    if (NotificationService.handlePendingTap()) return;
    final args = Get.arguments;
    if (args is Map && args[askAccessibilityArg] == true) {
      // Same flow as Home's Start button; does nothing if permission is already granted.
      // Waits 2 s on Home first (user sees Home, then the sheet) and only if Home is still the screen.
      _askTimer = Timer(askAccessibilityDelay, () async {
        if (Get.currentRoute == Routes.main) await startService(firstRun: true);
        _askNotifications();
      });
    } else if (args is Map && args[showAppOpenPaywallArg] == true) {
      // onReady runs after Home's first frame; Splash is already removed from the stack.
      unawaited(_showReturningUserPaywall());
    } else {
      // Returning users: right after Home's first frame (no timer).
      WidgetsBinding.instance.addPostFrameCallback((_) => _askNotifications());
    }
  }

  Timer? _askTimer;

  Future<void> _showReturningUserPaywall() async {
    if (RemoteConfigService.shouldShowPaywallOnOpen()) {
      await presentPaywall(source: PaywallPlacements.appOpen, auto: true);
    }
    if (!isClosed) _askNotifications();
  }

  /// One-time OS notification prompt, only while Home is the visible screen and no Accessibility flow is running
  /// (first run: after the Accessibility sheet / guide has finished, never on top of it).
  void _askNotifications() {
    if (_startingService || Get.currentRoute != Routes.main) return;
    NotificationService.requestPermissionOnce();
  }

  @override
  void onClose() {
    ScreenAnalyticsObserver.setTab(null);
    _askTimer?.cancel();
    super.onClose();
  }

  /// Home's Start button / the first-run prompt. [firstRun]: wait [guideDelay] after the sheet closes, and let the
  /// guide's "Go to setting" drop back to Home (see [homeOnSettingsArg]).
  Future<void> startService({bool firstRun = false}) async {
    if (_startingService) return;
    _startingService = true;
    try {
      final state = AppStateService.to;
      await state.refreshPermission();
      if (state.permissionGranted.value) return;
      if (!await showAccessibilityPermissionSheet()) return;
      if (firstRun) {
        await Future<void>.delayed(guideDelay);
        if (Get.currentRoute != Routes.main) return; // user already moved on
      }
      // The Home switch stays OFF until the user applies a design (Apply turns it on).
      await Get.toNamed(Routes.howToEnable, arguments: firstRun ? {homeOnSettingsArg: true} : null);
      await state.refreshPermission();
    } finally {
      _startingService = false;
    }
  }

  void selectTab(int i) {
    if (i == tabIndex.value) return;
    tabIndex.value = i;
    AppReviewService.maybe?.scheduleOnHome();
  }

  void openSearch() => Get.toNamed(Routes.search);
  void openFavorites() => Get.toNamed(Routes.favorites);
  void openPremium() => presentPaywall(
    source: PaywallPlacements.headerCrown,
    onLoadingChanged: (loading) => isOpeningPaywall.value = loading,
  );

  /// Back: non-home tab → Home; Home → confirm exit.
  Future<void> handleBack() async {
    if (tabIndex.value != homeTab) {
      selectTab(homeTab);
      return;
    }
    if (_confirmingExit) return;
    _confirmingExit = true;
    try {
      final exit = await showExitSheet();
      if (exit) {
        await NotificationService.scheduleOnExit();
        SystemNavigator.pop();
      }
    } finally {
      _confirmingExit = false;
    }
  }
}
