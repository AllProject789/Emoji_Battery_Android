import 'package:get/get.dart';

import '../../routes/app_pages.dart';
import 'ad_service.dart';
import 'overlay_service.dart';
import 'notification_service.dart';
import 'recurring_reminder_service.dart';

/// Launcher app shortcuts (long-press the icon): "Explore new battery icon" simply opens the app (nothing to
/// handle), "Uninstall" runs Splash (+ splash interstitial) → Sorry screen → … (paywall → Home).
/// Android side: `res/xml/shortcuts.xml` + `MainActivity` (`takeLaunchAction` / `launchAction`).
class LaunchShortcut {
  LaunchShortcut._();

  static const uninstall = 'uninstall';

  /// Set by the Uninstall shortcut; the splash reads it ([takePendingUninstall]) instead of opening Language /
  /// Onboarding / Home, and preloads the Sorry screen's native meanwhile.
  static bool pendingUninstall = false;

  static bool takePendingUninstall() {
    final pending = pendingUninstall;
    pendingUninstall = false;
    return pending;
  }

  static Future<void> init() async {
    final action = await OverlayService.takeLaunchAction();
    if (action == uninstall) pendingUninstall = true;
    if (action == RecurringReminderService.launchAction) {
      NotificationService.handleTap(RecurringReminderService.payload);
    }
    OverlayService.listenForLaunchActions(_onRunning);
  }

  /// The app was already open (background / another screen) when the shortcut was used: same flow via the splash.
  static void _onRunning(String action) {
    if (action == RecurringReminderService.launchAction) {
      NotificationService.handleTap(RecurringReminderService.payload);
      return;
    }
    if (action != uninstall) return;
    const skip = {Routes.uninstall, Routes.uninstallReason};
    if (skip.contains(Get.currentRoute)) return;
    pendingUninstall = true;
    AdService.maybe?.skipNextAppOpen(); // no Welcome Back / app-open ad on top of the shortcut flow
    if (Get.currentRoute != Routes.splash) Get.offAllNamed(Routes.splash);
  }
}
