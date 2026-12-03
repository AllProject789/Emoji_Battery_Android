# RevenueCat setup (Emoji Battery Customize)

Code is plumbing only: no products are hard-coded and no Flutter paywall exists. The paywall is the design
published in the RevenueCat dashboard, shown natively with `RevenueCatUI.presentPaywall`.

## What the dashboard must contain
- **Android public SDK key** (in code): `goog_wRSYvulezIXpYewiPoPAOGqwSHO`
  (`SubscriptionService.androidApiKey`).
- **Entitlement id: `premium`** (`SubscriptionService.entitlementId`). Attach every subscription product to it.
  `AppStateService.isPremium` is true exactly while `premium` is active.
- **Offering**: the *current* (default) offering with at least one package, and a published paywall on it.
- **Placements** (optional targeting; an unknown/unset placement falls back to the current offering):
  `settings`, `header_crown`, `unlock_sheet` (`lib/app/data/paywall_placements.dart`).
- No products/offering yet (or empty offering, or offline): tapping any premium button shows a toast
  ("Premium is not available right now...") - no crash.

## Flow
- `SubscriptionService.init()` runs from `SplashController.onReady` (unawaited, never delays splash): configure SDK,
  customer-info listener, link Facebook/Adjust ids, preload the offering for every placement above.
- `presentPaywall(source:)` (`lib/app/helper/paywall_flow.dart`) is the single entry: Settings "Get Premium",
  header crown, "Get All Styles" in the unlock sheet (a successful purchase closes the sheet and continues Apply).
  Cached offering = opens instantly; still loading = the app's loading card until ready (8 s timeout, then toast).
- After purchase/restore: customer info refreshed, `isPremium` set (ads, pet positions, Apply sheet already gate on
  it), Facebook/Adjust `logPurchase` called with the product behind the premium entitlement.
- Returning from the paywall Activity does not trigger Welcome Back / app-open ad (`skipNextAppOpen`).
- Android: `PaywallActivity` is themed `RevenueCatPaywallTheme` (white navigation bar); `BILLING` permission declared.

## Logs / analytics
`[Paywall] ...` debugPrint for every step. Events: `BT_PAYWALL_OPEN_<SRC>`, `_PURCHASED_`, `_RESTORED_`, `_CLOSED_`,
`_FAILED_` (e.g. `BT_PAYWALL_OPEN_HEADER_CROWN`).

## Close (X) button (3 s delay) - implemented
The paywall is NOT shown with `RevenueCatUI.presentPaywall` any more: route `/paywall` (`modules/paywall/`) hosts
`purchases_ui_flutter`'s embedded `PaywallView(displayCloseButton: false)` full screen, with OUR X top-left.
- The X is hidden + untappable (Opacity + IgnorePointer, layout reserved) until `PaywallController.closeVisible`,
  flipped by a Timer started in the screen's own `onReady`; Android back is blocked until then, then closes like the X.
- Delay: Remote Config key `subscription_Close_Icon_Show_Time` (seconds, inside `initialFlowAds`, bundled 3,
  `0` = immediately, missing/invalid = 3) via `RemoteConfigService.getPaywallCloseDelaySeconds()`.
- **Remove the X / dismiss component from the dashboard paywall design** - ours is the only close.
  No Restore button is added in code; if the design keeps one, its callbacks are handled (`onRestoreCompleted`).
- Route opens instantly with the cached offering (else the loading card, 8 s timeout, toast). A short-lived off-screen
  `PaywallView` warm-up (`helper/revenuecat_paywall_warmup.dart`, 4 s, only when an offering exists, cancelled when the
  real paywall opens) runs after splash. Tests: `test/paywall_close_delay_test.dart`.

## Unverified
Never run on a device; no real offering/products existed to test against.

## App-selected paywall language (2026-11-21)

RevenueCat native UI does not inherit GetX translations. `SubscriptionService` sets `PurchasesConfiguration.preferredUILocaleOverride` from the saved app language at startup. Language confirmation calls `syncPaywallLocale()`; presentation rechecks it before obtaining an offering. Runtime changes call `Purchases.overridePreferredUILocale`, cancel the warm-up, and invalidate app-side offering cache and in-flight results from the previous language. English maps to `en-US`, Portuguese to the dashboard’s `pt-BR`, and the remaining languages use their picker code. Missing/unsupported saved languages fall back to English.

Chrome inspection confirmed the published version has all 13 picker languages; no dashboard edits or publication were needed. The test phone had app language `hi` and Android `en-US`, exposing the missing locale override. Tests cover native-channel locale arguments, runtime changes, pre-config selection, retries, and cache invalidation.

## Inline loading and Android rendering (2026-11-21)

Splash still starts RevenueCat configuration and all four placement preloads. Crown and Settings now provide `onLoadingChanged` to the shared paywall entry helper: while configuration/offering retrieval is pending, the small spinner replaces the entry icon and the current screen stays visible. Repeated taps are ignored. Failure clears the loader and leaves the current screen visible; only an available offering pushes the paywall. Get All Styles retains its existing loading card. Purchases/RevenueCat UI are pinned to 10.18.1, matching nutrition_tracker, to enable `AndroidPlatformViewMode.hybridComposition` for both the warm-up and embedded paywall. The close-delay/back behavior stays in the existing Flutter host.

The data preloader alone cannot eliminate native view creation delay. The paywall route is non-opaque until Android’s `PaywallFrameWaiter` reports a committed frame from the embedded RevenueCat view. During this phase the prior page keeps painting and the entry loader remains active; the mounted paywall stages just off-screen at its real size and opacity so native rendering can proceed. Reveal changes opacity on that same view, then starts the close-X delay. The native wait times out after 8 s and exits to the previous page if no frame is committed. This is a first-frame signal, not a guarantee that every remote image has finished downloading.

## Full-resolution image preparation (2026-11-23)
`presentPaywall` now awaits `SubscriptionService.preparePaywallImages(offering)` before creating the route. Native `PaywallImagePreparation` resolves the offering’s RevenueCat workflow (modern paywalls do not necessarily include Offering.paywallComponents), collects workflow screen image URIs, and awaits full-resolution results in RevenueCat’s own Coil ImageLoader. Legacy offerings use their component/template asset lists. Requests time out after 8 s; unavailable images retain the previous screen and clear the entry loader. After image readiness, the native view must keep full width/no pending layout for 500 ms before reveal and close-timer start.

The native helper deliberately uses internal APIs from the existing pinned Android SDK 10.29.0 and Coil 2.4.0, matching purchases_flutter/purchases_ui_flutter 10.18.1. Keep these aligned and test workflow and legacy paths when upgrading RevenueCat. There is no screenshot capture, image processing or image upload in the final implementation.

Final reveal staging: the native subtree remains at opacity 1 and full viewport dimensions. A translation leaves one physical pixel in the viewport while preparing, which permits Android draw/frame delivery while Home/Settings stays visible. Reveal moves the same native view to offset zero, avoiding the opacity-based render/fit change observed on OPPO. The render-gate widget test verifies off-screen staging and zero-offset reveal. User confirmed the installed OPPO result. Analyzer clean; all 183 tests pass.
