# Ads — working rules and current flow

Updated: 2026-12-03. Read this before changing ads. Keep it current when behavior changes;
put dated implementation details in [HISTORY.md](HISTORY.md).

## Sources of truth

- Bundled/live-config payload: [remote_config.json](../assets/config/remote_config.json).
- Placement keys and native layouts: [ad_keys.dart](../lib/app/data/ad_keys.dart).
- Actual AdMob unit IDs: [ad_ids.dart](../lib/app/data/ad_ids.dart).
- Loading, caching, counters and presentation: [ad_service.dart](../lib/app/data/services/ad_service.dart).
- Config validation/default behavior: [REMOTE_CONFIG.md](REMOTE_CONFIG.md).
- Do not publish Firebase config, change unit IDs, build/install, or change test/live mode unless requested.

## Names and sheet entries

- Use a short placement key, such as `int_battery`, `nat_unlock` or `int_sub_close`.
- **For new placement keys, keep the base name shorter than 15 characters.**
  Current code/tests allow up to 15; existing `nat_lang_en_sel` is exactly 15 and remains
  an approved compatibility exception. Do not silently rename configured keys.
- Append tier suffixes in the placement sheet: **`_hi_1`, `_hi_2`, `_all`**.
  Example: `int_battery_hi_1`, `int_battery_hi_2`, `int_battery_all`.
- Config uses the base key only: `int_battery`, not `int_battery_all`.
  The sheet names include the suffix and can be longer than the base key.
- These names are distinct from Google's actual `ca-app-pub-…/…` unit IDs; store those exact IDs unchanged.
- Each code mapping has three slots in `[hi1, hi2, all]` order. Blank IDs skip safely.
  Never borrow another placement's IDs to fill missing new units.
- Owner will supply final units after all placements are finalized. These currently have all three slots blank:

| Base key | Format / purpose |
| --- | --- |
| `int_battery` | Home + View More battery-tap interstitial |
| `int_sub_close` | Unpaid subscription-close interstitial |
| `nat_lang_en` | English region screen before selecting a region |
| `nat_lang_en_sel` | English region screen after selecting a region |

## Config rules

- `initialFlowAds`: serving switches and counts. Premium/platform/SDK gates still apply.
- `preloadAds`: **opt-in; missing key = false**. A valid remote section replaces the bundled
  preload section completely. A missing remote section also means no configured preloads.
  Without a usable remote config, the bundled JSON's explicit flags are the offline configuration.
- Serving flags and priorities still inherit bundled values when omitted remotely. Do not confuse
  that behavior with the special missing=false preload rule.
- **Do not add preload variables or calls for on-demand ads.**
  `int_battery` and `int_sub_close` have neither a preload call nor a `preloadAds` entry.
- Keep `preloadAds.rew_free=false` only for older app versions. This version ignores that flag
  for rewarded loading: the loader is called only inside `showRewarded()` after Get it Free.
- Bundled priorities currently match the owner's live JSON: **all `[3]`**.
  `[3]` = all only; `[3,2]` = all then hi2 on failure; `[1,2,3]` = hi1 → hi2 → all.
  Never append tiers omitted by config. Success stops the waterfall.
- Other current bundled values: `int_spl_wait=11`, `nat_bg_count=4`, `int_battery_count=2`.
- Config changes invalidate cached ads and stale loads. The owner publishes the complete JSON.

## Startup and first-run flow

1. Start the first Remote Config fetch/activation before AdMob. Splash can render meanwhile.
   AdService waits up to 8 seconds before consent/SDK startup. First fetch bypasses Firebase's
   one-hour interval; later ordinary refreshes retain it. Failure/timeout uses current valid config.
2. On SDK readiness, request the Splash interstitial (`int_spl_flow`). It is requested every launch
   when serving is enabled, independently of its preload switch. Splash also starts the next-screen
   native preload: first language, unfinished onboarding, or Home, as appropriate.
3. Splash native (`nat_spl`) requests when its slot becomes visible. Navigation waits for the
   splash animation/interstitial flow, **not for a native impression**.
4. Normal first-run Language entry preloads `nat_lang_sel`, `nat_lang_en`, `nat_lang_en_sel`,
   `nat_ob1` and `nat_ob2`, subject to their preload switches. Show `nat_lang` on entry.
5. Non-English selection swaps the first-screen native to `nat_lang_sel`; confirm opens onboarding.
   Selecting English also stays on the first screen and shows `nat_lang_sel`; only the top-right ✓ opens `/language-region`.
6. Region screen: show `nat_lang_en`; choosing a region swaps to `nat_lang_en_sel`.
   Seven options: UK, US, Australia, New Zealand, India, Singapore, South Africa.
   The top-right ✓ (hidden until a region is selected) saves English + `english_region`, then opens onboarding. Back does not save the draft.
   Both language/region hints are small (28.r), appear after 2 seconds and hide on selection.
   The first-screen hint is positioned at right 52.w / top 24.h (moved left/down at owner request).
   The normal language confirm button is hidden until selection. Settings language behavior is unchanged.
7. OB1 shows `nat_ob1`, starts the full-screen native preload and ensures OB2's preload.
   OB2 shows `nat_ob2` and preloads OB3. The full native page sits between OB2/OB3:
   visible load wait up to 6 seconds; a loaded ad has a 3-second countdown; failure skips.
   OB3 shows `nat_ob3` and preloads Home's native.
8. Home consumes its native when the slot is visible. `HomeController.onInit` also preloads
   `nat_unlock` if explicitly enabled. Unlock sheet immediately consumes a ready compatible cache
   or waits for a pending load; no duplicate request. Otherwise it loads normally when opened.

Returning users skip Language/onboarding. Splash leads to Home and the configured automatic
paywall. Accessibility and notification sheets may add their own visible placements.

## Battery-tap counter

- Both Home battery tiles and View More battery tiles use **`int_battery`** and one AdService-session counter.
  Editor See More pick mode uses it too. Reopening View More/changing category does not reset it.
- `int_battery_count=N` uses first-then-every-N: N=2 → taps 1,3,5…; N=3 → 1,4,7…; N=1 → every tap.
- First View More battery tap is suppressed **once per app session**, even if its count is due.
  It still advances the shared counter when the placement can serve and no full-screen ad is active.
- Example with N=2: Home #1 shows; Home #2 skips; first View More #3 is suppressed;
  Home #4 skips; View More #5 shows.
- Existing unlock checks happen before this trigger; canceled unlocks do not reach it.
  Disabled/premium/busy-full-screen gates retain existing behavior.
- Home feature-card/View More-button taps use separate `int_home` counts. Search/Favorites are unchanged.
- Legacy `int_viewmore` config/IDs remain for compatibility; current battery handlers use `int_battery`.

## Subscription close and other full-screen ads

- `int_sub_close`: every unpaid close of a rendered paywall (X, back, dashboard dismiss).
  **No counter and no preload.** Hide the native paywall, attempt the interstitial, then pop the route.
  Duplicate dismiss callbacks are guarded. Purchase/restore success and unavailable/unrendered
  paywalls skip it. No-fill/failure still lets the user close.
- Eligible interstitials first consume an unused Splash interstitial or wait for its pending load.
  Only an empty cache requests the destination units. Cached revenue belongs to the original unit.
  No automatic refill; interstitial cache TTL is 50 minutes.
- `rew_free`: load on Get it Free only. Earned rewards and early dismissal retain their existing rules.
- `open_ad`: requested by Welcome Back on an eligible return; no startup preload.
  Own-ad returns are suppressed; configured away/gap and premium gates still apply.

## Native layouts and cache limits

| Layout | Height | Main placements |
| --- | --- | --- |
| Small / `adSmall` | 88 dp | Splash, Hide Apps, Gesture, Pet, Animation, Sticker, Island, How-to, Adjustment |
| Media / `adMedia` | 190 dp | Home, Unlock, Permission, editors, Customize/Settings, libraries, View More, backgrounds, Search/Favorites |
| Bottom / `adBottom` | 216 dp | OB1/OB2/OB3 |
| Large / `adLarge` | 284 dp | Language/selected language, both English-region ads, Icon, Uninstall; Exit preference |
| Collapsible / `adCollapsible` | 288 expanded; 88 collapsed/loading | Sticker expand |
| Full / `adFull` | Page height | Full-screen onboarding native |
| Compact / `adCompact` | 72 dp | Registered legacy layout; Splash now uses Small |

- Cache normally shares only matching layouts; prefer the requested placement's own preload.
  Language/region/onboarding pages wait for their own planned preloads instead of stealing the next page's.
- Shared native cache TTL is 50 minutes; a cached ad can be used by only one view at a time.
  A compatible shared cache may be consumed by another placement before the intended screen opens.
- Exit is cache-only: it can take an eligible unused fixed-height native from another layout,
  preserving that height. No cache means no ad/gap. Never request/preload/refill Exit.
- Home repeated slots are lazy/visible-only; forward scroll cache warming is configured separately.
  Do not introduce offscreen duplicate loads. Failed/disabled slots normally collapse their ad margins;
  intentional onboarding reserved slots are exceptions.
- **Known pending show-rate work:** changing Splash to Small only makes it layout-compatible with Hide Apps.
  The Splash widget still disposes its ad on leaving, including late results, without tracking impressions.
  It does not return an unused ad to cache. `cacheNextOnLeave` requests a new ad; it does not preserve the old one.
  Do not claim unused-Splash reuse is implemented.

## Before handing off an ad change

- Re-read the affected files; another session may be editing them.
- Preserve existing test/live mode and supplied IDs. Never click real ads during testing.
- Update this file, the config docs and AGENTS status/next steps for actual behavior changes.
- Run appropriate checks, `flutter analyze` and `flutter test` for code changes. State separately
  whether an APK was built/installed or a device flow was verified. Source tests are not device verification.
