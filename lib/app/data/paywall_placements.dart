/// RevenueCat placement ids (one per premium entry point). They must match the placements created in the
/// RevenueCat dashboard (see docs/REVENUECAT.md). An unknown placement falls back to the current offering.
class PaywallPlacements {
  PaywallPlacements._();

  static const settings = 'settings';
  static const headerCrown = 'header_crown';
  static const unlockSheet = 'unlock_sheet';

  /// Auto paywall over Home on every app open after the first session (see SplashController).
  static const appOpen = 'app_open';

  /// Warmed during Splash so the first tap opens instantly.
  static const preload = [settings, headerCrown, unlockSheet, appOpen];
}
