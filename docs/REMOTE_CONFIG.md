# Firebase Remote Config

Create one parameter in the existing Firebase project:

- **Key:** `EMOJI_BATTERY`
- **Data type:** JSON (a JSON string is also supported by the SDK).
- **Value:** the complete contents of `assets/config/remote_config.json`.

Publish the changes. Keep the three existing sections: `initialFlowAds`,
`preloadAds` and `googleAdsPriority`. Use the code's placement keys, for example
`nat_ob_full`; spreadsheet display names can differ. Flags must be JSON booleans,
counts/waits must be valid integers, and priorities contain positions 1–3.
Omitted serving/priority fields use bundled defaults; explicit `false` disables a placement. Remote `preloadAds` is opt-in: omitted keys or an omitted section mean false, without inheriting bundled true flags.
Do not include credentials or private account keys in Remote Config.

Each `googleAdsPriority` list is the exact tier sequence to request: `1` = hi1,
`2` = hi2, `3` = all. `[3]` requests only all and stops on success or failure;
`[3,2]` tries all, then hi2 only if all fails; `[1,2,3]` tries hi1 → hi2 → all
until one succeeds. Omitted tiers are never appended. Blank selected IDs are
skipped; if no selected ID is filled, the ad is unavailable without trying an
excluded tier. An omitted remote priority retains its bundled `[3]` selection. A truly missing or empty priority falls back to `[1,2,3]`.

On first install, the bundled JSON works without a network connection. On later
launches, the app restores its last validated config and Firebase's activated
cache before starting ads. The splash can render while the first fetch runs, but
AdService waits for fetch/activation before consent and AdMob SDK initialization.
The wait is bounded to 8 seconds. The initial fetch bypasses the one-hour cache interval;
subsequent resume fetches retain it. Failed fetches, timeouts and invalid JSON keep the current valid config.
The app saves only validated JSON to its last-good cache.

While the app is in the foreground, Firebase's `onConfigUpdated` stream fetches
published changes and the app activates them immediately. This bypasses the
one-hour interval used for ordinary fetches. The app also requests a refresh on
resume; Firebase manages reconnecting the real-time listener. Delivery depends
on network/service availability, so exact zero-latency updates cannot be promised.
An offline/background app catches up when it reconnects/returns to foreground.
If real-time updates do not arrive, verify the Firebase Remote Config Realtime
API is enabled for the project and that the published parameter targets this app.

Config notifications remove visible native/banner ads and cancel pending loads
from the old config. Cached ads are discarded and enabled preloads are restarted.
Priority/count updates apply to subsequent requests/triggers; a full-screen SDK
ad already being shown finishes normally. Disabling `open_ad` closes a Welcome
Back intro before it starts an ad. Disabling the full-screen onboarding native
skips its existing page; enabling it does not insert a new page midway through a
running onboarding sequence (it applies on the next entry).

Placement flags in `initialFlowAds` control whether ads run; premium users do
not see ads. To stop every placement, set its flags to false. Unit IDs remain
in `AdIds.realByPlacement`; blank tiers are skipped. The sole build switch is
`AdIds.isTestMode`: true selects Google test IDs, false selects configured live
IDs. Test/live mode and the Android AdMob app ID are build configuration, not
remotely switched by this parameter.

Reference: https://firebase.google.com/docs/remote-config/flutter/get-started

Validation in this change uses a fake backend and mocked ad SDK callbacks.
Publish-to-device delivery still needs a check against the Firebase console.

## View More category refresh and V1.4 Sticker native

`initialFlowAds.nat_viewmore_count` (battery View More), `nat_stk_lib_count` (Sticker Details/library), `nat_statusbar_count` (Status Bar Customize), and `nat_editor_count` (battery item editor) each default to `2`: the first View More native loads on entry, then refreshes every N actual category changes. Changes while a load is in progress are ignored (no queued follow-up request). A shown ad stays visible at least three seconds; a due refresh waits for that time and runs only once. Same-category taps do not count.

`nat_stk_expand` is the separate V1.4 Sticker collapsible native placement: initialFlowAds=true, preloadAds=false, googleAdsPriority=[1,2,3]. Existing nat_sticker and nat_custom IDs/layouts remain available unchanged. The new placement’s dedicated live hi1/hi2/all IDs were imported from the ADs (1.6) section on 2026-12-01; Sticker Library retains its separate units. Test mode continues to use Google’s native test ID. Publish the updated bundled JSON under EMOJI_BATTERY to control it remotely.

Status Bar Customize counts actual category changes in both Battery and Emoji sections toward the same native refresh threshold. Selecting an item, opening a section, or tapping the already-selected category does not count.

## Unlock sheet native preload

`preloadAds.nat_unlock` (bundled default `true`) warms the Unlock native when HomeController initializes. `false` skips this early request; opening the sheet still loads normally if `initialFlowAds.nat_unlock` permits it. The sheet consumes a ready matching native immediately or waits for its pending load, without a second request. Existing shared-layout cache rules apply, so another compatible placement can consume the cached ad first. `googleAdsPriority.nat_unlock` selects tiers as usual (`[3]` selects only `nat_unlock_all`); no ID is hardcoded. Premium/platform/placement gates remain.

## Home repeated native rows and scroll cache

In initialFlowAds, nat_home_repeat=true enables additional Home native slots; false retains only the original ad after Trending. nat_home_row_count=6 adds a native after every six following category rows (for example, after the sixth and twelfth rows below Trending). Extra slots use the existing nat_home IDs, layout and margins, with no automatic leave refill or off-screen tab refresh. Changes to these controls rebuild the Home slots when config activates.

No extra Home-row ad is preloaded just by opening Home. When repeats are enabled and there is at least one repeat slot, starting a user vertical scroll calls the shared native cache warmer. A matching cached/in-flight ad suppresses another preload, and a direct visible native request also suppresses background warming. Horizontal carousel scrolling and programmatic scrolling do not trigger it. A visible slot consumes the cached ad or waits for its current preload. An unseen cached ad remains available until consumed, invalidated or the existing 50-minute cache TTL expires. Later user scrolls can warm the cache again after consumption. nat_home=false/premium/platform gates still apply.

## Exit native: cache only

`initialFlowAds.nat_exit` remains the Exit on/off switch. Its existing `googleAdsPriority` entry and stored live IDs are retained. Opening Exit consumes one compatible, unused native already in cache; it never requests, preloads, waits for an in-flight ad or refills on close. Without a compatible cached ad, the sheet opens without an ad or reserved ad space. First-run Language/onboarding reservations and fullscreen layouts are not borrowed. Any Exit preload attempt is ignored, even if an external config enables it.

The cached layout and its actual fixed dp height are selected before the sheet opens. The open sheet cannot receive a later cached ad or switch its layout. Disabling serving while it is open hides the ad within the already-fixed bounds, so the sheet does not jump. Cached ad revenue remains attributed to its original loaded unit; Exit does not request its retained unit IDs in this cache-only flow.

## Interstitial cache first

An eligible counted interstitial trigger first uses an unused cached Splash interstitial. If the Splash preload is still running, it waits for that bounded request instead of starting a parallel one. Only an empty cache after completion starts the destination placement’s normal waterfall (8-second request budget). Existing placement flags, premium checks and trigger counts still apply; skipped triggers leave the cache untouched. No automatic refill is added. Cached interstitials expire after 50 minutes and are invalidated on config changes. Revenue remains attributed to the originally loaded unit, while the show event identifies the destination trigger. Config keys, IDs and priorities remain unchanged.

## Backgrounds repeated natives

`initialFlowAds.nat_bg_count` sets how many background templates precede each native, bundled default `4` (after templates 4, 8, 12…; invalid/missing numeric fallback remains 3). `nat_bg` remains the placement on/off gate and its existing IDs/priorities are retained. The native uses the same 190 dp media layout as Status Bar Customize. Ad-only margins collapse on failure/disable.

Only forward user vertical scrolling warms one shared media ad via refillNative, once per drag; cached/pending/visible loads suppress duplicate warm-up requests. Upward, horizontal and programmatic scrolling do not warm the cache. Slots load when visible and retain their state while scrolling, with no retry simply because a visited slot reappears and no refill on disposal. Unconsumed preloads remain in the shared cache under its existing TTL/config rules. Returning from Backgrounds refreshes the editor native; it consumes matching cached media or waits for its in-flight preload before requesting another. Premium and destination placement gates still apply.

### Home tab return after repeated-native failure

Repeated Home slots reset both successful and failed ads when returning to Home. Failed zero-height slots regain their loading bounds, then request only when visible; hidden slots wait until reached. This tab-return behavior remains active with `reloadOnScrollHome=false`. Scroll cache warm-up still stops after the first Home visit. A request already in progress is retained through tab switches instead of duplicated.

Dedicated nat_stk_expand, nat_uninstall and int_uninstall hi1/hi2/all IDs are populated from the live placement sheet as of 2026-12-01. Their existing remote flags/priorities and no-preload rules are unchanged. Other missing hi1 IDs remain blank and skip safely.


## December 3 live defaults and new placements

The bundled JSON now uses the supplied live values: all priorities `[3]`, `int_spl_wait=11`, `nat_bg_count=4`, existing event keys and flags retained. It adds `preloadAds.nat_unlock=true` plus:

| Key | Serving | Preload | Count / behavior |
| --- | --- | --- | --- |
| `int_battery` | true | No preload key | `int_battery_count=2`: shared Home/View More battery taps 1,3,5… |
| `nat_lang_en` | true | true | English region screen before selection; Large native |
| `nat_lang_en_sel` | true | true | English region screen after selection; Large native |
| `int_sub_close` | true | No preload key | Every unpurchased rendered paywall close; no counter |

Home battery tiles and both View More modes use `int_battery`. One counter belongs to the AdService session, survives category/page returns and reads the configured interval per tap. The first View More battery tap is suppressed once per session but advances that same counter; it can therefore suppress an otherwise-due tap. Search/Favorites remain unchanged; Home feature cards still use their separate `int_home` counter. The old `int_viewmore` settings/IDs are retained for compatibility but these battery handlers no longer use them.

On a normal first-run language screen, both English-region placements are preloaded (as well as existing selected-language/onboarding preloads). Selecting English stays on the language screen; the top-right ✓ opens `/language-region`: UK, US, Australia, New Zealand, India, Singapore, South Africa. Selection swaps `nat_lang_en` to `nat_lang_en_sel`; The top-right ✓ (hidden until selection) returns the region, saves `english_region` and English language, then opens onboarding. Back persists no region. Selecting English swaps the first-screen ad to nat_lang_sel; the region page opens only on ✓. Settings language behavior is unchanged. Own-preload reservations cover both new region placements.

`int_sub_close` runs after hiding the native paywall, before popping its route. Duplicate dismiss callbacks are guarded. Purchase/restore success and an unrendered/unavailable paywall skip it. It uses the existing cache-first presentation path with normal premium/placement gates; no dedicated preload or count is used. No-fill/failure still closes the paywall.

All three unit-ID slots for these four new placements are blank at the owner's request, pending the final sheet. Existing IDs are retained. No Firebase publish has been performed; copy the complete bundled JSON when ready.


## Preload opt-in cleanup

Rewarded loading is called only inside showRewarded (Get it Free); no startup/config/Home preload invokes it. Keep preloadAds.rew_free=false solely for older app versions; this version does not read it for rewarded loading. int_battery and int_sub_close have no preload calls or preloadAds entries; it loads on an eligible tap. Missing preload keys evaluate false. A validated remote config now replaces the preloadAds section instead of merging bundled preload flags: only explicit true remote entries enable preloading. With no usable remote config, explicit flags in the bundled JSON remain the offline configuration. Placement/priority merging is unchanged.
