/// Central catalog of every Firebase Analytics event name in this app.
///
/// Rules (so the data is usable WITHOUT Firebase admin access):
///  * Every name starts with `BT_`, upper snake case, **max 40 chars** (Firebase limit).
///  * The whole story is in the NAME (screen + action), because event *parameters*
///    only show in Firebase reports after an admin registers custom dimensions.
///    Parameters are still sent (screen/label/txt) and appear in the BigQuery export.
///  * Names are built from static strings only (never user text), because Firebase
///    caps an app at 500 distinct event names.
///
/// Families:
///  * `BT_<SCREEN>_OPEN` / `BT_<SCREEN>_CLOSE`      — automatic, every route/sheet/dialog/tab
///  * `BT_<SCREEN>_CLK_<LABEL>`                      — automatic, every tap ([TapAnalytics])
///  * `BT_APP_*`, `BT_ACCESS_*`, `BT_APPLY_*`, `BT_AD_*`, `BT_LANG_*`, … — explicit business events below
class AnalyticsEvents {
  AnalyticsEvents._();

  static const prefix = 'BT_';
  static const maxLength = 40;

  // --- App lifecycle -----------------------------------------------------
  static const appForeground = 'BT_APP_FOREGROUND';
  static const appBackground = 'BT_APP_BACKGROUND';

  // --- Accessibility (overlay service) ----------------------------------
  static const accessOn = 'BT_ACCESS_ON';
  static const accessOff = 'BT_ACCESS_OFF';

  /// Real success funnel: sent to Accessibility settings → on return granted / not. Rate = GRANTED / SETTINGS_OPEN.
  static const accSettingsOpen = 'BT_ACC_SETTINGS_OPEN';
  static const accGranted = 'BT_ACC_GRANTED';
  static const accNotGranted = 'BT_ACC_NOT_GRANTED';

  // --- Keep running after close (Home card; Xiaomi Autostart) ----------------
  /// Card shown (once per app session) → Set up / X. Xiaomi only: real Autostart state when the user comes back
  /// from Set up. Rate = AUTOSTART_ON / KEEPALIVE_SETUP.
  static const keepAliveShow = 'BT_KEEPALIVE_SHOW';
  static const keepAliveSetup = 'BT_KEEPALIVE_SETUP';
  static const keepAliveClose = 'BT_KEEPALIVE_CLOSE';
  static const autostartOn = 'BT_AUTOSTART_ON';
  static const autostartOff = 'BT_AUTOSTART_OFF';

  // --- Apply flow --------------------------------------------------------
  static const applyStart = 'BT_APPLY_START';
  static const applyCancelled = 'BT_APPLY_CANCELLED';
  static const applyDone = 'BT_APPLY_DONE';
  static const applyNeedsPermission = 'BT_APPLY_NEEDS_ACCESS';
  static const turnedOff = 'BT_TURNED_OFF';

  // --- Launcher "Uninstall" shortcut (Sorry + Why-uninstall screens) -------------
  static const uninstallShow = 'BT_UNINSTALL_SHOW';
  static const uninstallKeep = 'BT_UNINSTALL_KEEP'; // any "stay" button on the Sorry screen → paywall → Home
  static const uninstallStill = 'BT_UNINSTALL_STILL'; // "Still want to uninstall" → Why screen
  static const uninstallNoReason = 'BT_UNINSTALL_NO_REASON'; // Uninstall tapped with nothing selected
  static const uninstallCancel = 'BT_UNINSTALL_CANCEL';

  /// Reason chosen when Uninstall is confirmed: `BT_UNINSTALL_RSN_NOT_FUN`, … (static ids only, ≤ 40 chars).
  static String uninstallReason(String reasonId) => _clamp('BT_UNINSTALL_RSN_${_clean(reasonId)}');

  // --- Language / onboarding / review ------------------------------------
  /// `BT_LANG_PICK_EN`, `BT_LANG_PICK_HI`, …
  static String languagePicked(String code) => _clamp('BT_LANG_PICK_${_clean(code)}');
  static String onboardingPage(int page) => 'BT_ONB_PAGE_$page';
  static const reviewShown = 'BT_REVIEW_SHOWN';
  static const reviewRateNow = 'BT_REVIEW_RATE_NOW';
  static const reviewNotNow = 'BT_REVIEW_NOT_NOW';

  // --- Daily notification (NotificationService) -----------------------------
  static const notifPermissionAllow = 'BT_NOTIF_PERMISSION_ALLOW';
  static const notifPermissionDeny = 'BT_NOTIF_PERMISSION_DENY';
  static const notifScheduled = 'BT_NOTIF_SCHEDULED';
  static const notifTap = 'BT_NOTIF_TAP';

  // Recurring inactivity notification (native delivery continues with the app closed).
  static const notifRepeatScheduled = 'BT_NOTIF_REPEAT_SCHEDULED';
  static const notifRepeatCancelled = 'BT_NOTIF_REPEAT_CANCELLED';
  static const notifRepeatPosted = 'BT_NOTIF_REPEAT_POSTED';
  static const notifRepeatTap = 'BT_NOTIF_REPEAT_TAP';
  static const notifRepeatFailed = 'BT_NOTIF_REPEAT_FAILED';

  // One-hour retention notification; shared prefix, all strictly below 40 characters.
  static const notif1hScheduled = 'BT_NOTIF_1H_SCHEDULED';
  static const notif1hCancelled = 'BT_NOTIF_1H_CANCELLED';
  static const notif1hFailed = 'BT_NOTIF_1H_FAILED';
  static const notif1hTap = 'BT_NOTIF_1H_TAP';

  // --- Ads (no ad content, only outcomes) --------------------------------
  static const adRewardEarned = 'BT_AD_REWARD_EARNED';
  static const adRewardDismissed = 'BT_AD_REWARD_DISMISSED';
  static const adRewardNoFill = 'BT_AD_REWARD_NOFILL';

  /// `placement` = the ad key, e.g. `int_home` → `BT_AD_SHOW_INT_HOME`.
  static String adShown(String placement) => _clamp('BT_AD_SHOW_${_clean(placement)}');

  // Ad funnel (same idea as Meowdoku's AD_NO_NETWORK / AD_NO_FILL / AD_SHOW_FAILED / AD_SKIPPED): the placement is in
  // the NAME so it is readable without custom dimensions. Params also carry `type` and `placement`.
  /// Every unit of the placement failed with a network error (user offline / flaky connection).
  static String adNoNetwork(String placement) => _clamp('BT_AD_NONET_${_clean(placement)}');

  /// Every unit of the placement failed for another reason (no fill, config, timeout).
  static String adNoFill(String placement) => _clamp('BT_AD_NOFILL_${_clean(placement)}');

  /// An ad loaded but could not be shown.
  static String adShowFailed(String placement) => _clamp('BT_AD_SHOWFAIL_${_clean(placement)}');

  /// An ad was due but not attempted (count gate, another full-screen ad showing, …). Param `reason`.
  static String adSkipped(String placement) => _clamp('BT_AD_SKIP_${_clean(placement)}');

  // --- Paywall (RevenueCat dashboard paywall) -----------------------------
  /// `BT_PAYWALL_OPEN_SETTINGS`, …_PURCHASED_, …_RESTORED_, …_CLOSED_, …_FAILED_ (source = placement id).
  static String paywall(String action, String source) => _clamp('BT_PAYWALL_${_clean(action)}_${_clean(source)}');
  static String paywallOpen(String source) => paywall('OPEN', source);
  static String paywallPurchased(String source) => paywall('PURCHASED', source);
  static String paywallRestored(String source) => paywall('RESTORED', source);
  static String paywallClosed(String source) => paywall('CLOSED', source);
  static String paywallFailed(String source) => paywall('FAILED', source);

  // --- Screens & taps ------------------------------------------------------
  static String screenOpen(String screen) => _clamp('BT_${screenBase(screen)}_OPEN');

  static String screenClose(String screen) => _clamp('BT_${screenBase(screen)}_CLOSE');

  /// Tap on a labelled control. If the name is too long the label is trimmed first.
  static String click(String screen, String label) {
    final s = screenBase(screen);
    final head = 'BT_${s.length > 16 ? s.substring(0, 16) : s}_CLK_';
    final l = _clean(label);
    final room = maxLength - head.length;
    return '$head${l.length > room ? l.substring(0, room) : l}';
  }

  /// `/dynamic-island` → `DYNAMIC_ISLAND`.
  static String screenBase(String route) => _clean(route.startsWith('/') ? route.substring(1) : route);

  static String _clean(String raw) {
    final s = raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');
    return s.isEmpty ? 'X' : s;
  }

  static String _clamp(String name) => name.length > maxLength ? name.substring(0, maxLength) : name;
}
