import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../helper/app_toast.dart';
import '../app_strings.dart';
import '../permission_strings.dart';
import '../../model/catalog_item.dart';
import '../../model/status_bar_config.dart';
import 'ad_service.dart';
import 'overlay_service.dart';
import 'storage_service.dart';
import 'analytics_service.dart';
import 'analytics_events.dart';
import 'screen_analytics_observer.dart';

/// App-wide reactive state. Registered permanently in main():
/// `Get.put(AppStateService(), permanent: true)` → use `AppStateService.to`.
class AppStateService extends GetxService with WidgetsBindingObserver {
  static AppStateService get to => Get.find<AppStateService>();

  /// Favourite item ids (♡ on item cards).
  final RxSet<String> favorites = <String>{}.obs;

  /// Premium items unlocked via "Get it Free" (rewarded ad — mocked for now).
  final RxSet<String> unlocked = <String>{}.obs;

  /// Android accessibility service switched on (read from the OS on start + every resume).
  final RxBool permissionGranted = false.obs;

  /// In-app "Enable or disable the emoji battery" switch (persisted; off until the first Apply).
  final RxBool overlayOn = false.obs;

  /// Premium user. Starts from the last RevenueCat result saved on this phone, then RevenueCat keeps it current.
  final RxBool isPremium = false.obs;

  /// Home card under the Enable card: "keep emoji battery on after closing the app" → phone's Autostart page.
  /// Shown after a successful Apply on phones that kill the overlay with the app, until X or Set up.
  final RxBool keepAliveCard = false.obs;

  /// The APPLIED status bar config (what the overlay shows).
  /// Editors keep their own draft and call [applyConfig] on Apply.
  final Rx<StatusBarConfig> config = const StatusBarConfig().obs;

  /// Set when we sent the user to system settings AND want a success / error toast on the return.
  bool _awaitingPermission = false;

  /// Analytics only: the user was sent to Accessibility settings / to the Autostart page and has not come back yet.
  bool _accessFunnelPending = false;
  bool _autostartFunnelPending = false;
  bool _keepAliveShownLogged = false;

  @override
  void onInit() {
    super.onInit();
    favorites.addAll(StorageService.favorites);
    unlocked.addAll(StorageService.unlocked);
    overlayOn.value = StorageService.overlayOn;
    isPremium.value = StorageService.premiumCached;
    ever<bool>(isPremium, (v) => StorageService.setPremiumCached(v));
    config.value = StorageService.statusBarConfig;
    WidgetsBinding.instance.addObserver(this);
    _syncNative();
  }

  /// Call after every successful Apply and on every resume. On Xiaomi the real Autostart state decides: the card
  /// stays until Autostart is allowed (Set up alone does not hide it) or the user closes it with X. Other OEMs: shown
  /// once until Set up / X (their state cannot be read).
  Future<void> offerKeepAlive() async {
    if (StorageService.keepAliveCardDone || !permissionGranted.value) {
      keepAliveCard.value = false;
      return;
    }
    if (!StorageService.hasAppliedBattery && !overlayOn.value) return;
    if (!await OverlayService.needsBackgroundSetup()) return;
    final allowed = await OverlayService.autostartAllowed();
    if (_autostartFunnelPending && allowed != null) {
      _autostartFunnelPending = false;
      AnalyticsService.logEvent(allowed ? AnalyticsEvents.autostartOn : AnalyticsEvents.autostartOff);
    }
    keepAliveCard.value = allowed != true;
    if (keepAliveCard.value && !_keepAliveShownLogged) {
      _keepAliveShownLogged = true;
      AnalyticsService.logEvent(AnalyticsEvents.keepAliveShow);
    }
  }

  /// X on the card: never show it again.
  Future<void> dismissKeepAlive({bool byUser = true}) async {
    if (byUser) AnalyticsService.logEvent(AnalyticsEvents.keepAliveClose);
    keepAliveCard.value = false;
    await StorageService.setKeepAliveCardDone();
  }

  Future<void> openKeepAliveSettings() async {
    // Xiaomi: state is re-read on return (resume), so the card hides only once Autostart is really on.
    AnalyticsService.logEvent(AnalyticsEvents.keepAliveSetup);
    final known = await OverlayService.autostartAllowed() != null;
    if (!known) await dismissKeepAlive(byUser: false);
    _autostartFunnelPending = known;
    await OverlayService.openBackgroundSettings();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      refreshPermission().then((_) {
        if (keepAliveCard.value || overlayOn.value || _autostartFunnelPending) offerKeepAlive();
      });
    }
  }

  /// Push everything the native overlay needs (it persists it, survives app kill).
  Future<void> _syncNative() async {
    await OverlayService.applyConfig(config.value);
    await OverlayService.setEnabled(overlayOn.value);
    await OverlayService.setNotAllowedApps(StorageService.notAllowedApps);
    await OverlayService.setGestures(StorageService.gestures);
    await refreshPermission();
  }

  Future<void> refreshPermission() async {
    final granted = await OverlayService.isServiceEnabled();
    final wasAwaiting = _awaitingPermission;
    _awaitingPermission = false;
    if (permissionGranted.value != granted) {
      AnalyticsService.logEvent(granted ? AnalyticsEvents.accessOn : AnalyticsEvents.accessOff);
    }
    permissionGranted.value = granted;
    if (_accessFunnelPending) {
      _accessFunnelPending = false;
      AnalyticsService.logEvent(granted ? AnalyticsEvents.accGranted : AnalyticsEvents.accNotGranted);
    }
    if (wasAwaiting) {
      showAppToast(granted ? '${PermissionStrings.enabled} 🎉' : PermissionStrings.enableInSettings, success: granted);
    }
  }

  /// Opens Settings → Accessibility; [refreshPermission] runs when the user comes back.
  /// [announce] false = no toast on return (first-run flow: the user just lands on Home, success or not).
  Future<void> requestPermission({bool announce = true}) async {
    _awaitingPermission = announce;
    _accessFunnelPending = true;
    AnalyticsService.logEvent(AnalyticsEvents.accSettingsOpen);
    AdService.maybe?.expectAccessibilityReturn();
    await OverlayService.openAccessibilitySettings();
  }

  bool isFavorite(String id) => favorites.contains(id);

  void toggleFavorite(String id) {
    favorites.contains(id) ? favorites.remove(id) : favorites.add(id);
    StorageService.setFavorites(favorites.toSet());
  }

  /// Reads both observables BEFORE the short-circuit so an `Obx` that calls this
  /// always subscribes to something (GetX throws "improper use of GetX" otherwise —
  /// that rendered free items as red error boxes).
  bool isLocked(CatalogItem item) {
    final premiumUser = isPremium.value;
    final unlockedNow = unlocked.contains(item.id);
    return item.isPremium && !premiumUser && !unlockedNow;
  }

  void unlock(String id) {
    unlocked.add(id);
    StorageService.setUnlocked(unlocked.toSet());
  }

  void setOverlayOn(bool v) {
    overlayOn.value = v;
    StorageService.setOverlayOn(v);
    OverlayService.setEnabled(v);
  }

  /// True while the applied design is still the untouched default: nothing has been applied yet.
  bool get nothingApplied => config.value == const StatusBarConfig();

  /// The in-app on/off switches (Home card, Settings). Turning ON with nothing applied would show nothing at all, so
  /// tell the user to apply a design first and leave the switch off. Turning OFF always works. Apply itself calls
  /// [setOverlayOn] directly.
  void toggleOverlay(bool on) {
    if (on && nothingApplied) {
      showAppToast(AppStrings.applyAnyFirst, success: false);
      return;
    }
    setOverlayOn(on);
  }

  Future<void> setNotAllowedApps(Set<String> packages) async {
    await StorageService.setNotAllowedApps(packages);
    await OverlayService.setNotAllowedApps(packages);
  }

  /// Switching a feature OFF takes effect immediately: no Apply, no ad sheet, no permission flow.
  /// Only the APPLIED config changes (unsaved draft edits of other settings stay in the editor).
  /// Turning something ON / changing it still goes through Apply (ad sheet first).
  Future<void> turnOffNow(StatusBarConfig Function(StatusBarConfig applied) off) async {
    final applied = config.value;
    final next = off(applied);
    if (next == applied) return; // was not applied → nothing to switch off
    await applyConfig(next);
    AnalyticsService.logEvent(AnalyticsEvents.turnedOff, params: {'screen': ScreenAnalyticsObserver.current});
    showAppToast(AppStrings.turnedOff);
  }

  Future<void> applyConfig(StatusBarConfig next) async {
    config.value = next;
    await StorageService.setStatusBarConfig(next);
    await OverlayService.applyConfig(next);
  }
}
