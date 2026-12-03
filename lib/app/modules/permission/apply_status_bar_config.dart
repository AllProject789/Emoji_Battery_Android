import 'dart:async';

import 'package:get/get.dart';

import '../../Widgets/unlock_sheet.dart';
import '../../data/services/app_state_service.dart';
import '../../model/status_bar_config.dart';
import '../../routes/app_pages.dart';
import 'accessibility_permission_sheet.dart';
import '../../data/services/analytics_service.dart';
import '../../data/services/analytics_events.dart';
import '../../data/services/screen_analytics_observer.dart';

bool _applyInProgress = false;

/// Permission is requested only after an explicit Apply. Keep the chosen config
/// across the Android Settings trip, and report success only once permission is on.
Future<bool> applyStatusBarConfig(StatusBarConfig next) async {
  if (_applyInProgress) return false;
  _applyInProgress = true;
  AnalyticsService.logEvent(AnalyticsEvents.applyStart, params: {'screen': ScreenAnalyticsObserver.current});
  try {
    // Every Apply first shows the Unlock sheet / ad loader (ad is a mock for now → phase 3: rewarded ad).
    if (!await showApplySheet()) {
      AnalyticsService.logEvent(AnalyticsEvents.applyCancelled, params: {'step': 'unlock_sheet'});
      return false;
    }
    final state = AppStateService.to;
    await state.refreshPermission();
    if (!state.permissionGranted.value) {
      AnalyticsService.logEvent(AnalyticsEvents.applyNeedsPermission);
      if (!await showAccessibilityPermissionSheet()) {
        AnalyticsService.logEvent(AnalyticsEvents.applyCancelled, params: {'step': 'permission_sheet'});
        return false;
      }
      // Persist after consent so a low-memory process restart preserves this design.
      await state.applyConfig(next);
      state.setOverlayOn(true);
      if (!state.permissionGranted.value) await Get.toNamed(Routes.howToEnable);
      await state.refreshPermission();
      if (state.permissionGranted.value) {
        AnalyticsService.logEvent(AnalyticsEvents.applyDone);
        unawaited(state.offerKeepAlive());
      }
      return state.permissionGranted.value;
    }
    await state.applyConfig(next);
    state.setOverlayOn(true);
    AnalyticsService.logEvent(AnalyticsEvents.applyDone, params: {'screen': ScreenAnalyticsObserver.current});
    unawaited(state.offerKeepAlive());
    return true;
  } finally {
    _applyInProgress = false;
  }
}
