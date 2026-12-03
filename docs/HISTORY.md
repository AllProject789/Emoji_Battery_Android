# HISTORY — verbatim snapshot of the old AGENTS.md (taken 2026-11-19 before the cleanup)

The current, clean handoff is `AGENTS.md`. This file keeps every dated note (what was changed, why, how it was verified) in case a detail is needed. Some entries here are superseded by later ones — when two entries disagree, `AGENTS.md` wins, then the newest dated entry here.

---

# AGENTS.md — Emoji Battery (Flutter) · handoff for Claude / Codex

Read this whole file before changing anything. It is the single source of truth for
scope, structure and conventions. Update the **Progress** table when you finish work.

## 1. What we are building
A clone of **Emoji Battery Icon Customize** (`com.tstudio.emojibatteryicon`, Play Store) in Flutter, Android first.
The user replaces the system status-bar battery with cute emoji/sticker batteries, themes, animations,
a notch, fake "troll" battery %, etc. Real overlay = native Android AccessibilityService (phase 2).

- **Design (UI to copy, pink theme):** `docs/reference/target_app/*.png` ← match these.
- **Features / flows reference (older clone, same features, different UI):** `docs/reference/*.png`.
- **Full plan + screen-by-screen notes:** `docs/PLAN.md` (section 0 = UI direction).
- **Image generation for Codex:** `docs/codex/ASSET_PROMPTS.md` (exact file paths + prompts, split into chats).
- **Battery art via the ChatGPT app (preferred):** `docs/codex/CHATGPT_APP.md` — one sprite-sheet image per
  category, style refs in `docs/codex/style_refs/`, drop the sheet in `tools/sheets/` and
  `tools/watch_sheets.py` (venv: `tools/.venv`) slices it into `assets/images/...` automatically.
- App display name (for now): **Emoji Battery Customize**. Package remains `com.emoji.battery.and.icon.changer`.

## 2. Scope right now (phase 1 = UI only)
DO:
- Proper, polished UI for every screen below, mock data, smooth animations where they help
  (entrance stagger, press scale, AnimatedSwitcher on selection, page transitions, preview updates).
- Ads = placeholders only (`NativeAdCard`, `BannerAdCard`). Keep them where the target app has ads.
- Premium = `ensureUnlocked(item)` → Unlock sheet ("Get it Free" mock rewarded ad unlocks the item).

DO NOT (later phases):
- ❌ Paywall screen ("Get All Styles" just shows a "coming soon" toast).
- ❌ Stickers feature and the Home **first row** (feature carousel: Sticker / Dynamic Island / Pet On Screen).
  Leave a `// TODO(later): feature carousel` where it goes.
- ❌ Real ads SDK, IAP, native overlay, remote catalog.

## 3. Tech + structure (same style as the user's `nutrition_tracker` project)
- Flutter 3.38 / Dart 3.10, **GetX** (routing + state + DI), **flutter_screenutil** (design 360×800),
  shared_preferences, flutter_animate, google_fonts (Baloo 2).
- Run `flutter analyze` → must be **0 issues** before you stop.

```
lib/
  main.dart                      ScreenUtilInit → GetMaterialApp(initialRoute: Routes.splash)
  app/
    theme/   app_colors.dart     AppColors, AppGradients, AppRadii, AppShadows, AppMotion
             app_text_styles.dart AppTextStyles.heading/title/subtitle/body/button/caption (sp applied inside)
             app_theme.dart, app_icons.dart (asset paths for non-catalog art)
    model/   catalog_item.dart (CatalogItem, Category, ItemKind), status_bar_config.dart (StatusBarConfig, StatusIcon)
    data/    app_strings.dart (+ <module>_strings.dart per module), mock_catalog.dart (MockCatalog)
             services/storage_service.dart (static prefs), services/app_state_service.dart (AppStateService.to)
    helper/  app_toast.dart (showAppToast)
    routes/  app_pages.dart, app_routes.dart (Routes.*)
    Widgets/ shared widgets (see below)
    modules/<feature>/{bindings,controllers,views}/   one folder per screen
             permission/accessibility_permission_sheet.dart  (showAccessibilityPermissionSheet())
```

### Conventions
- Screen = `XView extends GetView<XController>`; state in controller as `.obs`; `Obx` in view.
  Binding registers the controller; route added in `app_pages.dart` (already done for all screens).
- Navigate: `Get.toNamed(Routes.editor, arguments: {...})`, back: `Get.back()`.
- Sizes: `.w` `.h` `.r` `.sp` everywhere (design 360×800). Colors only from `AppColors`/`AppGradients`.
  Text only via `AppTextStyles`. Copy text in `app/data/<module>_strings.dart`, not inline.
- Every screen root = `GradientScaffold`. Sub-screens use `SimpleScreenHeader` pinned on top.
- Animations: `flutter_animate` (`.animate().fadeIn().slideY()`, `interval:` for lists),
  `TapEffect` for press scale, `AnimatedSwitcher`/`AnimatedContainer` for selection changes.
  Keep motion short (AppMotion.fast/medium). No janky infinite animations except small loops.
- Images: never `Image.asset` directly for catalog/brand art — use `AppImage(path, fallback: ...)` or
  `ItemThumb(item)`; they fall back to drawn art (BatteryGlyph / emoji) until Codex PNGs exist.
- Locked items: `if (!await ensureUnlocked(item)) return;` before applying.
- Applied config: `AppStateService.to.config` (Rx<StatusBarConfig>); editors keep a draft and call
  `AppStateService.to.applyConfig(draft)` then `showAppToast(AppStrings.appliedSuccess)`.
- Each module owns only its folder. Shared stuff → `Widgets/`, `data/`, `theme/` (coordinate).

### Shared widgets (lib/app/Widgets)
| Widget | Use |
|---|---|
| `GradientScaffold`, `AppCard`, `SectionHeader`, `BarLabel`, `LabeledSlider`, `ColorSwatchRow` | common_widgets.dart |
| `AppGradientButton`, `AppOutlinedButton`, `SmallGradientPill`, `RoundIconButton`, `ViewMorePill` | custom_btn.dart |
| `SimpleScreenHeader` | back + centered title |
| `TapEffect` | press scale |
| `ItemCard` | square item tile, ♡ favourite, 👑 lock badge, selected state |
| `AppImage`, `ItemThumb` | asset with drawn fallback |
| `BatteryGlyph` | drawn cute battery (fallback art + preview) |
| `StatusBarPreview(config:)` | live custom status bar preview |
| `NativeAdCard`, `BannerAdCard` | ad placeholders |
| `ensureUnlocked(item)` / `UnlockSheet` | unlock_sheet.dart |

## 4. Screens / modules
| Route | Module | What (match `docs/reference/target_app/`) |
|---|---|---|
| `/splash` | splash | 01: pastel cloud bg, mascot on pink "85%" battery, title, progress bar, "This action may contain advertising". → language (first run) / onboarding / main |
| `/language` | language | 03: "Select language" + ✓ top-right, rounded rows with flag, pink selected border; native ad bottom. args `fromSettings` |
| `/onboarding` | onboarding | 04: 3 pages, full-bleed pastel illustration, bold title + subtitle, dots, "Next"/"Get Started"; native ad bottom |
| sheet | permission | 05: Accessibility Permission explainer, "I have read and agree" checkbox, Agree / Close, native ad. Shown after explicit Home Start or Apply when Accessibility is missing; never automatically |
| `/main` | main | Shell: header (title "Emoji Battery" + Search / Crown / ♡ round buttons), Home-only Enable/Start card while permission is missing; tab body, bottom nav Home·Customize·Setting, banner ad |
| tab | home | 06/07: [first row carousel — LATER], sections per category: title + View More, horizontal row of `ItemCard`. Tap → unlock check → editor with item preselected |
| `/category` | category | View More: grid of a category (+ chips to switch category) |
| `/search` | search | search field, native ad, "Most Searched 🔥" chips, Recommend grid, results grid / empty state |
| `/favorites` | favorites | ♡ items grid / empty state |
| tab | customize | 10/11: bento: big pink "Status Bar Customize" (→ editor), Notch, Animation, native ad, Battery Troll card |
| tab | settings | 12: Get Premium banner (→ toast for now), native ad, rows: Emoji battery on/off (only with permission), Language Setting (English ›), Not-Allowed App, Privacy Policy, Share, Rate, version |
| `/editor` | editor | 13–16: Status Bar Custom — preview strip, one scrolling card of collapsible sections: Size (height/left/right), Battery (category tabs + grid + percent size/color), Emoji (tabs + grid + size), Theme (bg color + templates), Customize Icon (10 toggles), sticky gradient Apply, native ad |
| `/icon-settings` | icon_settings | Editor → Customize Icon → tap a tile. One screen per StatusIcon (refs `docs/reference/target_app/icon_screens/`): basic = Show + Size + Icon Color (Airplane/Ringer/Hotspot/Wifi/Signal/Charge); Date & Time adds Show Date, Date Format, Date Style; Emotion = Show + size + emoji grid; Data adds Data Type 2G–9G; Animation = preview + enable + size + pet grid. Works on a copy of the editor draft: ✓ pops with the config, back discards |
| `/how-to-enable` | how_to_enable | After Apply consent: **How to enable**, 3 numbered cards: select Downloaded Apps → select Emoji Battery Customize → Turn On. No step-heading icons. Step 2 service row contains the shared app icon on the left (`AppIcons.appIcon`), with the tap hand on the right. No extra Allow/shortcut panel. Sticky **Go to settings**; native handoff returns to app when enabled |
| `/troll` | troll | Battery Troll: preview + enable switch + fake % slider + template grid, Apply |
| `/animation` | animation | Animation: preview card, Enable switch, size slider, style grid, Apply |
| `/notch` | notch | Notch: preview, enable switch, notch style grid, Apply |
| `/pet` | pet | Get Your Pet: enable switch, 6 slots, size, pet library, Apply → native PetOverlayView |
| `/dynamic-island` | island | Dynamic Island: native live draft preview, Setting / Island / Position sheets, pendant library, Apply |
| `/gesture` | gesture | Settings entry → master toggle, tap/down/right actions, action dialog + launcher-app picker; native persisted gestures |
| `/not-allowed` | not_allowed | Apps that hide the battery icon — mock app list with switches, Save |

## 5. Phases
1. **UI (now)** — section 4, mock data, ad placeholders, unlock sheet (mock).
2. **Native overlay** — Kotlin AccessibilityService drawing the status bar (TYPE_ACCESSIBILITY_OVERLAY),
   battery receiver, MethodChannel `battery_overlay` (`applyConfig(json)`, `isServiceEnabled`,
   `openAccessibilitySettings`), not-allowed apps (foreground pkg), gestures.
3. **Ads** — AdMob: app open, interstitial (capped), native, collapsible banner, rewarded unlock.
4. **IAP + Paywall** — weekly / yearly (+ 3-day trial), "Get All Styles", crown button, Get Premium.
5. **Later features** — Stickers, Dynamic Island, Pet On Screen (Home first row), remote catalog,
   localisation, analytics.

## 6. Device testing notes
- Test phone: TECNO Spark 7 (720×1600, ~2.8 GB RAM, Android 11). `flutter run` with USB.
- adb drops when battery is full because of Tecno "Safe charging" → disable it while testing.
- Low RAM: close other apps if the app gets killed during splash.

## 7. Progress
| Area | Status |
|---|---|
| Foundation (theme, routes, widgets, services, mock data) | ✅ done |
| splash / language / onboarding / permission sheet | ✅ built, analyze clean · verified on Spark 7 (prior session) |
| Splash loading pattern | ✅ 2026-11-19: continuous moving 30% pink / 20% blank segments; no full-bar completion or empty-track pause. Loader repeats independently of the existing 2.5-second routing timer; timer/animation disposed on close. Analyze = 0 issues. Latest spacing change not reinstalled, per user |
| main shell / home / category / search / favorites | ✅ built, analyze clean · verified on Spark 7 (prior session) |
| editor | ✅ built, analyze clean · verified on Spark 7 (prior session) |
| customize / troll / animation / notch / settings / not_allowed | ✅ built, analyze clean · verified on Spark 7 (prior session) |
| Codex assets (see docs/codex/ASSET_PROMPTS.md) | ✅ 2026-11-18: all PNG art generated. Re-sliced 194 catalog images with corrected green key/alpha; generated 12 backgrounds + 13 brand/onboarding/feature/empty-state images. Home, editor Battery/Emoji, Troll, Animation, Notch and splash/customize art visually verified on Spark 7. All 221 PNGs match the rebuilt/installed APK; analyze = 0 issues |
| Phase 2 native overlay | ✅ verified on device: draws over the real status bar, live Apply, in-app on/off switch, real battery %/charging, troll %, Not-Allowed hiding (tested with Chrome) |
| Gesture screen + native actions | ✅ implemented, analyze clean, debug APK built · ⏳ device verification pending (adb disconnected during build) |
| Shared editor shell + language entrance | ✅ implemented, analyze clean · preview/Apply shell verified with new art on Spark 7; language scroll check still pending |
| Per-icon screens (`/icon-settings`) + native per-icon size/colour, date, data type | ✅ built, analyze clean, 5 tests pass · verified on Spark 7 (Wifi, Data, Date & Time, Emotion, Animation; Apply → real overlay shows bold "Wed, Nov 18") |
| How-to hand + permission sheet layout | ✅ second hand moved left and mirrored to point right; only permission description scrolls, controls/ad pinned. Verified on Spark 7; 2 layout regression tests pass; analyze clean |
| Accessibility enable return + header crown | ✅ one-shot native return implemented; guide return tests pass; clean analyze and APK installed. New transparent crown PNG wired to header · ✅ Settings → service enable → Home confirmed on Spark 7 |
| Reference enable guide + Home header icons | ✅ title How to enable; 3 cards with no heading icons; app icon inside step 2 service row on left and tap hand on right; ending Turn On without extra Allow panel. Guide layout test passes. Header icons 44 units, gaps 6; analyze clean |
| App name + logo exploration | ✅ display name set to Emoji Battery Customize (Android/iOS, splash/header, guide/service label); package unchanged · distinct-composition 90% logo sheet ready in `docs/codex/logo_variants/emoji_battery_customize_distinct_90_variants.png`; Side Hug launcher installed from Downloads/AppIcons (Android + iOS resources) |
| Explicit Accessibility flow | ✅ no automatic launch popup; Home shows Enable emoji battery to begin / Start only while permission is missing. Start and Apply open permission flow explicitly; allowed state hides Home card. On/off remains in Settings. Flow tests pass, analyze clean; APK installed |
| Home tile art + borders | ✅ larger battery art, stronger lavender 2.r borders; other grids retain defaults. Analyze clean, APK built |
| Stickers (pulled forward from phase 5) | ✅ 2026-11-18 built: Home first-row Sticker card + Customize "Status Bar Stickers" → `/sticker` (Show Sticker, My Sticker n/5 with ➖, Edit → Adjustment size/rotate/D-pad, Add Sticker tabs + View More `/sticker-library`, Cancel/Save). Native full-screen touch-through `StickerOverlayView`; library = emoji sticker art. Analyze clean, APK installed · ⏳ device check pending |
| Reference online sticker catalog | ⏳ 2026-11-19: found v2 sticker categories/list API paths in APK; GET requires signed headers (401). 21 GIFs are the bundled pack only; online count unresolved. Phone reconnected: no shared-storage sticker files; private cache denied and run-as unavailable (release app). Additional assets require supported export/catalog access or original artwork. See docs/asset-investigation/README.md |
| Reference sticker animation check | ✅ 2026-11-19: observed open WC 2026 library via wireless ADB; 6-second recording confirms changing poses (run/kick, trophies, confetti), not just whole-image bounce. Also navigated to Mid-Autumn at user request; loaded grid and animation captured (mid-autumn-loaded.png/.mp4). Encoding/source files still unknown. Evidence: tools/verification/sticker-reference/motion.mp4 and motion-frames.png |
| Home first row + animated art + Pet On Screen | 2026-11-19: Home first row restored (Sticker · Dynamic Island · Pet On Screen). **Drop-in art:** `lib/app/data/asset_index.dart` reads the AssetManifest at startup; any `.gif`/`.webp`/`.png` in `assets/images/stickers/<cat>/` or `assets/images/pets/<cat>/` is listed automatically (animated beats PNG with the same name; a new folder needs only a pubspec line). Native `overlay/AssetDrawables.kt` plays GIF/animated WebP via ImageDecoder (Android 9+), used by StickerOverlayView and new `PetOverlayView` (bottom strip above nav bar, pets walk/turn/pause, GIFs mirrored walking left, PNGs hop). `/pet` "Get Your Pet": enable switch, 6 slots, size, library, Apply (`StatusBarConfig.petsEnabled/pets/petSizeDp`). ✅ Verified on Spark 7: pets walk/turn/mirror over the launcher; animated WebP sticker plays in the overlay at its saved spot/size. Gotcha: AnimatedImageDrawable ignored setBounds on the overlay (drew at intrinsic size at 0,0) → always draw via `AssetDrawables.drawInto` (canvas translate+scale). GIF tip: PIL GIF export can lose alpha (black box) — prefer animated WebP. ⚠️ `assets/images/stickers/love/s_01.webp` is a TEMP test sticker (wobbling chibi) — delete when real stickers land. Dynamic Island card → "Coming soon" toast |
| Dynamic Island | ✅ 2026-11-19 built + verified on Spark 7. `/dynamic-island` (`modules/island`): stage, Setting (Show Pendant, Left/Right side None·Pendant·Emoji) / Island (Animated = resident pill, Charging) / Position (X, Y, size %, Reset) sheets, enable switch, pendant library, Apply. Config `island*` fields in StatusBarConfig. Pendants: drop-in `assets/images/pendants/<cat>/`, fallback = pets + chibi stickers. Native `overlay/IslandOverlayView.kt`: black pill over the camera, side art, swinging pendant, ⚡ "Charging xx%" expand for 4 s on ACTION_POWER_CONNECTED. **Live preview:** the overlay window sits above the app, so while the screen is open Flutter sends the draft via `previewIsland(json)` and the native view draws it (Flutter `IslandLayer` is only the fallback when the overlay isn't running). Geometry constants shared: `IslandGeometry` (Dart) = `IslandOverlayView` companion (Kotlin). Not built: Message/Music/Bluetooth islands (need notification listener), long-press expand, drag-to-position |
| Home polish 2026-11-19 | ✅ View More arrow = Lottie `assets/lottie/view_more.json` (package `lottie`, tinted textPrimary, `ViewMorePill` everywhere). Header buttons 38 units, 10 gaps, `AppColors.headerButton` brighter lavender; Enable card slimmer (5.h padding, 6.h gap). First row now 4 full-bleed illustrated cards (Sticker · Dynamic Island · Pet On Screen · Customize→editor), art from ChatGPT (Chrome, 2×2 sheet `tools/sheets/done/feature_cards.png` → `assets/images/home/feature_*.png`), 12sp titles + 20r chevron over a white fade. Verified on Spark 7 |
| Search + Island layout 2026-11-19 | ✅ Search field border 2.r `lilacStrong` (purple focused); Most Searched chips now white + lilac border (was dark navy). Dynamic Island screen matches the reference: back/stage, Setting·Island·Position, enable row + category tabs and Apply are FIXED, only the pendant grid scrolls inside its card; native ad removed (TODO(later): collapsible banner under Apply). Verified on Spark 7 |
| Customize tab redesign 2026-11-19 | ✅ Illustrated full-bleed cards (ChatGPT, light airy pastel, a different character each): Status Bar (bunny + rainbow battery), Notch (kitten on a phone notch), Stickers (star/heart/cupcake/rainbow), Animation wide banner (4 pets). Art in `assets/images/customize/art_*.png` (sources `tools/sheets/done/customize_cards.png`, `animation_banner.png`). `_ArtCard` = art + bottom white fade with title/subtitle (opacity .9→.97 so bright art never hides text); `_BannerCard` (Animation, 165.h) = art cropped tight on the pets (unicorn · duckling · bunny, `art_animation_wide.png`) + text straight on the sky over a left white fade (no plate, no empty gap). **Troll card unchanged** (user asked). Verified on Spark 7. ChatGPT tip: sessions expire fast — open several tabs and send prompts in parallel; avoid long multi-tile prompts (false content-policy flags), simple wording works |
| Enable card 2026-11-19 | ✅ Home-only again, but the `EnableCard` now lives INSIDE `HomeView` (fixed above the scroll list), not in the shell header — so tab switches only fade the tab and the shell layout never changes → no blinking. Left padding 18→10; 8.h gap between the card and the scroll area so scrolling cards never touch it. Verified on Spark 7 |
| Sticker screen fixes 2026-11-19 | ✅ Fixed back button added (top-left, last in the Stack); Add Sticker row clips inside its card (`Clip.hardEdge`, was spilling out); My Sticker tray has a FIXED height (100) so removing/selecting never resizes the card; remove badge now sits inside its tile's bounds with a 32r tap target (**gotcha: Flutter does not hit-test `Positioned` children outside their Stack's size, even with `Clip.none` — that is why it needed ~4 taps**). Verified on Spark 7: one tap removes one sticker |
| Launcher icon / Android 12 splash safe zone 2026-11-19 | ✅ Adaptive icon layers regenerated in `android/app/src/main/res/drawable-nodpi/`: `ic_launcher_fg.png` art = 64% of the 108dp canvas (first 54% looked tiny on square launchers; the original ~70% clipped the battery cap / bear on circular ones), `ic_launcher_bg.png` = clean lilac gradient (was a blurred ghost of the art). `splash_icon.png` art = 48% (Android 12 masks the splash icon to a circle of 2/3 → logo was cut). Rule: keep logo content inside the centre ~61% (66dp safe circle) of any adaptive foreground. Originals backed up only in the session scratchpad; source art = `assets/images/brand/app_icon.png`. Android <12 launch window (`drawable/launch_background.xml` + `drawable-v21`) uses the FULL logo `splash_logo.png` at 175dp — it must NOT use the padded `splash_icon.png`, which is only for the Android 12 circular splash (`values-v31`). Home: 8 more space under the first-row cards (row 170.h, bottom pad 22.h). Verified on Spark 7 |
| Apply ad sheet 2026-11-19 | ✅ EVERY Apply (Editor, Troll, Notch, Animation, Stickers, Pets, Island) goes through `applyStatusBarConfig` which now FIRST shows `showApplySheet()` = the "Unlock Items" sheet (Get it Free → mock "Loading ad…" 1.4 s, Get All Styles → coming-soon toast); dismissing it cancels the apply. THEN the normal flow: accessibility on → apply; off → permission sheet → How to enable → apply. Phase 3: replace the mock delay in `UnlockSheet._getFree` with a rewarded/interstitial ad. No crowns/premium items for now (the catalog has no `isPremium` items; `ensureUnlocked` stays for later). Skipped for premium users (`isPremium`). Tests updated (15 pass; Home test uses timed pumps because the looping Lottie arrows never settle) |
| Instant OFF 2026-11-19 | ✅ Feature switches on Animation / Notch / Pets / Dynamic Island / Stickers: turning OFF applies immediately via `AppStateService.turnOffNow(...)` (no Apply, no ad sheet, no permission flow, "Turned off" toast; only the APPLIED config changes, other unsaved draft edits stay). Turning ON or changing anything still needs Apply → ad sheet first. Troll already had "Turn off troll mode"; Settings on/off switch is instant too. New `test/turn_off_now_test.dart` (16 tests total pass). Test gotcha: `AppStateService.onInit` reloads config from prefs → set `state.config.value` AFTER `Get.put`. Verified on Spark 7 (Animation) |
| New categories + 3D art 2026-11-19 | ✅ 15 battery categories now. NEW (all art generated in Brave ChatGPT Plus, 8 parallel tabs, sliced by `tools/watch_sheets.py`): fruit, love, nature, bunnies, ocean, sweets, space, dino — BOTH `assets/images/batteries/<id>/b_01..12` and `assets/images/emojis/<id>/e_01..12`. REMADE batteries in the same style: food, cute, animal, trending, halloween (football/kpop keep the old art; emojis for the 5 remade ones are still the old sets). Style = glossy 3D vinyl-toy cartoon where the battery body IS the theme object (watermelon, rose, jellyfish, rocket, T-rex…), 70% charge segments, green chroma key → `--key-green` slicer. Home order: trending, cute, animal, fruit, love, nature, bunnies, ocean, sweets, space, dino, halloween, football, kpop, food. Prompts + subjects: `docs/codex/NEW_CATEGORIES.md`. Sources kept in `tools/sheets/done/`. ChatGPT workflow that worked: Brave Plus account via a second extension connection (`select_browser`), one tab per category, prompts typed as ONE line (no attachments needed), download blob with JS `fetch(img.src)` + `<a download>`; ⏳ not yet seen on the phone (it locked) |
| Dev gotcha: service "enabled" but overlay missing | After `adb install -r` / `am force-stop`, Android puts `BatteryOverlayService` in **Crashed services** (`adb shell dumpsys accessibility | grep -i crashed`) and will not rebind it, while Settings still shows it ON and the app reads `permissionGranted=true`. No overlay window is created (`dumpsys window windows | grep AccessibilityOverlay` is empty). Fix = switch "Emoji Battery Customize" OFF then ON in Settings → Accessibility (security setting → user does it). Not an app bug. |
| Editor polish 2026-11-19 | ✅ `CategoryTabs` (editor_widgets.dart) is now stateful: the selected tab is scrolled to the CENTER on open and on change (GlobalKeys + `Scrollable.ensureVisible(alignment: .5)`; off-screen tabs are jumped near first because ListView hasn't built them). Editor battery tiles use `padding: 2` (emoji 4) = bigger art in the same tile. Discard dialog icon = generated PNG `assets/images/common/discard_icon.png` (ChatGPT 3D bunny+notepad, keyed with `slice_sheet.py 1 1 … --key-green`; source `tools/sheets/done/discard_icon.png`). Football + K-Pop batteries remade in the 3D style (all 15 categories now new art). Verified on Spark 7. TODO: the Exit-app dialog (Home back) still uses a plain Material icon — same treatment if wanted. Home scroll position resets to top when returning from the editor |
| Splash + Language 2026-11-19 | ✅ Splash redesigned like the reference: light pastel wash (sky-lilac → pink → butter) + blooms + twinkling ✧ sparkles drawn in code (no busy cloud picture, no dark overlay), brand-gradient title, white track + brand-gradient fill that grows ONCE left→right over the splash (controller `progress.forward()`, 2.3 s) with a glow; navigation fires on loader completion (+120 ms), loader 2.0 s linear. Debug builds on the Spark 7 jank (bar stalls then jumps, next screen ~1 s late); the RELEASE build moves on right as the bar fills. Language screen: tap-hand hint only on the very first run (`!fromSettings && languageCode == null`), and a back arrow in the header when opened from Settings. Verified on Spark 7 (splash frames + Settings → Language → back) |
| Home ambient bubbles 2026-11-19 | ✅ `Widgets/floating_drops.dart` (`FloatingDrops`): ~18 very light translucent bubbles (white/pink/lilac, soft radial glass + rim + highlight) drifting up with a gentle sway behind the Home content (one ticker + one `CustomPainter`, `IgnorePointer`, pauses when the tab is hidden via the shell's `TickerMode`; 60 s loop with integer trips so the wrap is seamless). Now lives in the SHELL (`MainShellView`: Stack behind `_TabStack`) → same background on Home, Customize and Setting (one ticker; paused when a route is pushed over the shell). Heads-up: another session (fork) is editing `mock_catalog.dart` (curated Trending = 2 own + 8 picks, `_trendingPicks`, `_hiddenBatteries`) — builds can catch it mid-edit (Trending row showed 2 tiles once) |
| Splash Lottie loader 2026-11-19 | ✅ Splash loader = the LottieFiles "loading" animation by san_paul (https://lottiefiles.com/free-animation/loading-iew43eMiJN, free under the Lottie Simple License, ~1 KB `.lottie` from the public CDN). Baked a copy: `assets/lottie/splash_loader.json` (comp 540×22, rounded, WHITE track + brand-pink `#FF3D9A` sweeping segment, mask re-fitted; layer names are Chinese in the source). `_ProgressBar` in `splash_view.dart` plays it looping at 260.w × 260.w·22/540, with the old white/gradient bar as `errorBuilder` fallback (`_PlainBar`). Driven by its OWN controller (1.8 s per sweep, linear, repeat) so speed is calm; the JSON bar path was changed to -100 → 620 (fully off the track at both ends) so the loop wrap has no half-visible jump (original ran 0.87 s and jumped at the wrap). Hand-off timing is still the 2.0 s splash controller → route. Verified on Spark 7 |
| Phase 3–5 | not started |

### Reference Dynamic Island flow (captured 2026-11-19, for the next step)
- Screen: black island pill drawn at the top centre (over the camera), animated pendant character hanging under it; tabs **Setting / Island / Position**; "Enable to Dynamic Island" switch; Pendant grid by category (Trending, Christmas…) of animated GIFs; Apply.
- Setting sheet: Show Pendant; Left side / Right side = None · Emoji · Custom; long-press preview expands the island; Animated tab (Sticker / Text / Audio / Backdrop colour) and Charging tab (Icon / Background / Battery / Sound / Text); Save.
- Island sheet: Animated Island (resident), Charging Island ("Charging 100%"), Message Island (Set app; needs notification access), Music Island, Bluetooth Island — each with a switch + pill preview.
- Position: drag/resize box around island+pendant, ✓, "Reset to Default Position".

### Phase 2 map (native overlay)
- Kotlin: `android/app/src/main/kotlin/com/example/battery_customize/`
  - `overlay/PermissionReturn.kt` — arms a 5-minute, single-use return only when our app opens Accessibility settings; service connection brings MainActivity forward, resume cancels stale requests.
  - `MainActivity.kt` — MethodChannel `battery_overlay`: isServiceEnabled, openAccessibilitySettings,
    applyConfig(json), setEnabled(bool), setNotAllowedApps(list), setGestures(json), listLaunchableApps.
  - `overlay/BatteryOverlayService.kt` — AccessibilityService; TYPE_ACCESSIBILITY_OVERLAY window over the
    status bar; battery/time/airplane/ringer/wifi receivers; hides in Not-Allowed apps (window-state events).
  - `overlay/StatusBarOverlayView.kt` — draws the bar (same layout as Flutter StatusBarPreview); loads
    Codex PNGs from `flutter_assets/<asset path>`, drawn fallback otherwise; pet bounce; notch.
  - `overlay/GestureSettings.kt` — gesture action IDs/settings; disabled by default. Overlay view detects tap/down/right; service runs global actions or launches selected app, and updates NOT_TOUCHABLE with the master toggle.
  - `overlay/OverlayRender.kt` (payload parser), `overlay/OverlayStore.kt` (native prefs; survives app kill).
  - `res/xml/accessibility_service_config.xml` (window-state events only, no content access), manifest `<service>`.
- Dart: `lib/app/data/services/overlay_service.dart` (channel + `buildPayload`),
  `AppStateService.permissionGranted` (live, re-checked on resume) / `overlayOn` (in-app switch) /
  `requestPermission()` / `applyConfig()` pushes to native / `setNotAllowedApps()`.
- Known gaps: wifi/signal are drawn icons (signal strength not real), gesture device verification pending,
  overlay height = max(status bar, heightDp).
- Gotcha fixed: getActiveNetwork() needs ACCESS_NETWORK_STATE (crashed the service on Tecno);
  all system reads in the service are runCatching-guarded.

### Known follow-ups (small)
- Device check (Spark 7) done for ALL phase-1 screens (splash → language → onboarding →
  permission → home → view more → favourites → search → editor → customize → troll/animation/notch →
  setting → not-allowed). Debug builds take ~15–20 s to show the first frame on this phone.
- Fixed on device: Obx-without-observable red boxes (AppStateService.isLocked), hidden tabs showing
  through (TickerMode order in main_view), truncated labels, StatusBarPreview overflow in narrow cards
  (left/right groups scale down), search chips that led nowhere (HomeStrings.searchAliases).
- StatusBarConfig now has value equality + clearTrollTemplate/clearAnimation/clearNotch.
- Seen once, not reproducible: right after the permission sheet closed, tapping a Trending item
  opened the editor with a Football item. Watch for it.
- Fixed 2026-11-18: Troll / Animation / Notch share `Widgets/preview_apply_screen.dart` (pinned header, scrolling preview/content, sticky Apply and optional footer).
- Fixed 2026-11-18: language controller tracks entered row codes so recycled rows do not replay entrance animations.
- Gesture device checks: Settings entry and action dialog visually checked; Dart → native JSON persistence verified. APK installed successfully. USB dropped twice; action execution, Open App picker, restart persistence, disabled touch-through, refactored editors and language scroll checks still pending.
- Validation 2026-11-18: final `flutter analyze` = 0 issues; `flutter test test/gesture_flow_test.dart` = 2 passing flow tests (cancel vs Apply and preserved actions when disabled); final `flutter build apk --debug` succeeded. First updated APK installed with `adb install -r`; latest APK adds Change app in picker and awaits USB reconnect for reinstall. Screenshots: `tools/verification/`. No new runtime crash observed; older logcat contains the previously fixed ACCESS_NETWORK_STATE crash.
- Fixed 2026-11-18 (verified on Spark 7, `tools/verification/after_*.png`): cut card borders. Editor `EditorSectionTile` and `NativeAdCard` now paint the border via `foregroundDecoration` (fill/badge can't cover it); Home row `ListView` uses `clipBehavior: Clip.none` so card shadows aren't clipped into a hard band. Rule: bordered + clipped cards → border in `foregroundDecoration`. `StatusBarPreview` row is now `Positioned.fill` so its content is vertically centered.
- 2026-11-18: Customize tab hero card fallback art now has the reference's frosted mini status pill (rainbow battery · pink wifi · 🐻) under the 85% battery (`_MiniStatusPill`, `AppColors.rainbow`). Analyze clean · verified on Spark 7 (`tools/verification/after_7_customize.png`). Formatting: use `dart format -l 120` (project style).
- 2026-11-18: StatusBarConfig gained `iconSizes`/`iconColors` (keyed by StatusIcon, default 16dp / global `iconColor`),
  `showDate`, `dateFormat` (DateFormatStyle), `dateStyle` (DateTextStyle), `dataType`. Editor's global Icon color resets
  per-icon colours. Native: `OverlayRender.sizeDp()/color()`, date via SimpleDateFormat(Locale.US) mirroring Dart.
  Reference Charge screen not captured (ads kept catching taps); assumed same as Wifi. Don't automate taps in the
  reference app — its interstitials/native ads sit under tap targets. adb over Wi-Fi: `adb tcpip 5555` + `adb connect <ip>:5555`.
- 2026-11-18: Status-bar battery now sits like the reference: art box 2:1 (= battery PNGs), battery BODY centred
  on the bar's middle line (body centre at 70% of art height), character rises above; art height = 0.75 × bar ×
  (batterySizeDp/40). Flutter `_BarBattery` (status_bar_preview.dart) + `StatusBarBatteryArt` (drawn fallback, emoji
  above the body) and native `StatusBarOverlayView` share these numbers. Preview verified on Spark 7
  (`tools/verification/preview_battery_centered.png`); real overlay pending — reinstalling the APK turned our
  accessibility service off, so it must be re-enabled on the phone (reference app's overlay was showing instead).
- 2026-11-18: How-to-enable page added (`modules/how_to_enable`, `HowToStrings`). Art made in ChatGPT via the Chrome
  extension (1×3 sheet → `tools/slice_sheet.py 1 3 … --key-green`; source kept in `tools/sheets/done/how_to_sheet.png`).
  Verified on Spark 7 (`tools/verification/how_to_enable_final.png`): Start → Agree → guide → Go to Setting opens
  Accessibility (Tecno calls the list "Downloaded apps"; our service shows as "Emoji Battery"). Turning the service on
  is the user's step (security setting), so the auto-close after enabling is not yet device-verified.
- Resolved 2026-11-18: image generation became available in the Codex continuation; remaining backgrounds and Chats 1–2 art are generated (see art verification below).

- 2026-11-18: Matched the open reference permission sheet (`tools/verification/ref-how-to-current.png`): description is now a bounded scroll area with its own controller; title, checkbox, Agree/Close and full 220h native-ad placeholder stay fixed. Step 2 of How to enable uses a left-side mirrored hand pointing right; steps 1/3 retain their right-side hands. Verified on Spark 7 (`permission-fixed.png`, `permission-scrolled-fixed.png`, `how-to-hand-left-fixed.png` in `tools/verification/`). New `test/permission_layout_test.dart` passes at 360×800 and 360×640, checking scroll movement and fixed ad/button positions. Debug APK rebuilt/installed; `flutter analyze` = 0 issues.

### Handoff 2026-11-18 (Claude limit reached) — historical art status (completed below)
- Done & sliced (via ChatGPT in Brave + `tools/watch_sheets.py`): batteries ×7 categories, emojis ×7 categories, troll (12), animations (6), notch (8). Not yet viewed in the app — hot restart and check them.
- Pending art: `backgrounds.png` (6×2, no green, see docs/codex/CHATGPT_APP.md) and brand/onboarding single images (docs/codex/ASSET_PROMPTS.md Chats 1–2).
- Workflow per sheet: new ChatGPT chat → attach `docs/codex/style_refs/*` → prompt → download → move to `tools/sheets/<name>.png` (watcher slices to `assets/images/...`).
- Then: wire/verify new art in app (AppImage fallbacks), run `flutter analyze` (0 issues), update Progress table.

- 2026-11-18: Accessibility enable flow now brings our existing activity forward from `BatteryOverlayService.onServiceConnected` using a bounded one-shot request (`PermissionReturn.kt`). MainActivity resume cancels the request when the user backs out; guide's permission observer closes it after successful return. No routine reconnect/reboot launches the app. Two `permission_return_test.dart` cases pass for granted/denied guide return. Build/install done, analyze clean; service enable → Home confirmed on Spark 7: Android log shows Accessibility settings launched at 13:57:43, then MainActivity brought forward at 13:57:51 with flags 0x34000000. Native handoff consumed; service enabled and Home visible (tools/verification/enable-return-settings.png).
- 2026-11-18: Built-in image_gen generated `assets/images/common/crown_icon.png` (512×512, alpha): clean three-point gold crown with pink jewel, no mascot. `RoundIconButton.iconWidget` allows the header to show it via `AppImage` instead of the medal Material icon. Prompt recorded in `docs/codex/GENERATED_ART_2026-11-18.json`.

- 2026-11-18: Home header search/crown/heart buttons enlarged 40→44 design units; gaps reduced 10→6. Header crown PNG verified on-device.

- 2026-11-18: Inspected all four steps of the live reference How to use screen before editing (`ref-how-to-use-current.png`, `ref-how-to-use-step3.png`, `ref-how-to-use-step4.png` in `tools/verification/`). Per user, combined Turn On and Allow into card 3. Copy: 1. Select "Downloaded Apps" in Accessibility Setting.; 2. Select "Emoji Battery" (our actual Android service name); 3. Turn On and click "Allow". Removed mascot intro and guide ad to match reference; CTA now Go to settings. Reused drawn phone/hand art and added illustrated confirmation. Step 2 retains left-side hand pointing right. Switch demo now uses a cancellable timer. `test/how_to_use_test.dart` passes (three steps + sticky CTA through scroll); `flutter analyze` = 0 issues; arm64 debug APK built for Spark 7.

- 2026-11-18: Display name set to Emoji Battery Customize per user. Native service label and tutorial copy share that name; Home header uses two lines to fit beside the three action buttons. Six numbered logo variants generated as one comparison board using built-in image_gen (`docs/codex/logo_variants/emoji_battery_customize_comparison.png`, prompt alongside). Keep existing launcher art until the user selects an option. Longer service name is wrapped in phone mock-ups; guide regression test passes; analyze = 0 issues.

- 2026-11-18: User rejected the simplistic first logo board and supplied a mascot-group/battery reference. Generated a new 2×2 comparison (`docs/codex/logo_variants/emoji_battery_customize_reference_variants.png`) with detailed shaded animals, large 85% battery and pink/lavender starry background. Reference and prompt stored alongside. Existing launcher icon stays until selection; analyze clean.

- 2026-11-18: User requested distinct compositions instead of copying pets below/above the battery, all showing 90% charge. New comparison: `docs/codex/logo_variants/emoji_battery_customize_distinct_90_variants.png` (Side Hug, Sleepy Charge, Tilted Boost, Charging Orbit). New supplied reference and prompt stored alongside; generated with built-in image_gen. Launcher art awaits selection. Analyze clean.

- 2026-11-18: User selected Side Hug for a 512×512 export. Export saved as `docs/codex/logo_variants/side_hug_512.png` from the full-resolution comparison tile, excluding its heading/label. Launcher artwork is not replaced by this export request.

- 2026-11-18: Side Hug square export refined per user: `docs/codex/logo_variants/side_hug_512_full_bleed.png` (512×512 RGB PNG). Built-in image_gen extended the pastel background into the corners, removing the outer rounded mask/off-white margin. Prompt alongside. No launcher replacement requested. Analyze clean.

- 2026-11-18: User approved launcher replacement using `/Users/jeet/Downloads/AppIcons`. Copied all five supplied Android `mipmap-*/ic_launcher.png` files, generated all 15 existing iOS AppIcon PNGs from the supplied opaque `appstore.png`, and updated canonical `assets/images/brand/app_icon.png`. Existing manifest and iOS asset-catalog references remain valid; no package/name change. Icon sizes/opacity validated; `flutter analyze` = 0 issues; arm64 debug APK built/installed. New Side Hug 90% launcher icon visually verified on Spark 7 (`tools/verification/launcher-icon-installed.png`).

- 2026-11-18: Per user, removed automatic first-Home permission sheet and the main Enable/Start banner. Deleted its unused widget and first-prompt preference. Overlay on/off now lives in Settings and is visible only when Accessibility is granted. Every visual Apply uses `modules/permission/apply_status_bar_config.dart`: re-check live permission, request consent only if missing, preserve chosen config after Agree, await How to use/settings return, then report success and leave the editor only when permission is granted. Cancel leaves unapplied design unchanged. With existing permission, Apply directly updates/re-enables the overlay. Troll turn-off remains permission-free. Native return handoff is unchanged. `test/apply_permission_flow_test.dart` covers quiet fresh Home, cancellation, consent/grant and granted Apply; all 14 Flutter tests pass; analyze clean; arm64 debug APK built/installed. Spark 7 check: Home has no banner/popup; tapping Apply with permission off opens the sheet. Cancellation/grant paths are covered by the flow tests. Screenshots: `tools/verification/apply-only-*.png`.

- 2026-11-18: Per user, guide title is now How to enable, and every step header shows the same left-side app icon via `AppImage(AppIcons.appIcon)`. Source synced from Downloads/AppIcons/appstore.png to `assets/images/brand/app_icon.png`; replace this single asset to update all three guide icons. Removed the additional Allow illustration/copy from step 3, which now ends with Turn On. The real Android approval flow is unchanged. Guide test verifies title, shared icon in all steps, no extra Allow panel, and pinned settings CTA; test passes and analyze = 0 issues. Arm64 debug APK rebuilt and installed on Spark 7. Guide layout verified by widget test; phone service was already enabled during final install.

- 2026-11-18: User clarified to restore the Home Enable emoji battery to begin / Start card when Accessibility is NOT allowed. Added Home-only reactive `EnableCard`; hides for granted permission and on other tabs, reappears after revocation. MainShellController.startService explicitly opens consent → enable guide, with double-tap guard; no startup auto-prompt. Apply permission gating stays intact. Existing header/name changes from other work retained. Extended flow test covers card state, other-tab hiding, Start cancellation/consent and successful grant. Four flow tests pass; analyze = 0 issues; arm64 debug APK built and installed on Spark 7.

- 2026-11-18: Corrected guide icon placement per user: removed app icons from all three card headings. Only step 2 has the asset icon, inside its illustrated service row on the left where the hand used to be; hand moved back to the right. Still uses `AppIcons.appIcon` / `assets/images/brand/app_icon.png` for easy replacement. Guide layout test verifies a single icon and its position left of the hand; test passes, analyze = 0 issues, arm64 APK built and installed on Spark 7.

- 2026-11-18: Home battery thumbnails enlarged by reducing ItemCard art padding from 12 to 2 design units, retaining 96-unit tiles. Home-only borders now use AppColors.lilacStrong at 2.r instead of the light 1.5 border. Shared ItemCard exposes optional borderColor/borderWidth; other grids retain default styling. Analyze = 0 issues; arm64 debug APK built.

### Art verification 2026-11-18 (Codex continuation)
- Completed the handoff: all 194 catalog PNGs (84 batteries, 84 emojis, 12 troll, 6 animations, 8 notch) inspected as contact sheets; real art confirmed in Home rows, editor Battery/Emoji grids and Troll/Animation/Notch screens on Spark 7. Screenshots: `tools/verification/art/final-*.png`.
- Fixed `tools/slice_sheet.py`: remove background-connected chroma green instead of erasing/desaturating all green foreground (frog faces and charge segments were damaged); composite RGBA without applying alpha twice; preserve remainder pixels in grid boundaries; full-bleed backgrounds fill their target without transparent gutters. Reprocessed original sheets through `tools/.venv/bin/python tools/watch_sheets.py --once`; originals remain in `tools/sheets/done/`.
- Built-in image_gen generated `tools/sheets/done/backgrounds.png` (6×2, no green), sliced to `assets/images/backgrounds/bg_01..12.png` (1080×140, fully opaque), plus all 13 single images from ASSET_PROMPTS Chats 1–2 at their listed paths/sizes. Transparent assets retain real alpha. Prompt/source manifest: `docs/codex/GENERATED_ART_2026-11-18.json`. Contact sheets and size/alpha audit: `tools/verification/art/`.
- Existing pubspec entries were complete; no new entries required. ZIP verification confirmed all 221 PNGs in the final APK are byte-identical to the current asset files. `flutter run` used the connected Spark 7; final rebuilt APK installed successfully over Wi-Fi adb after USB dropped.
- Validation: `flutter analyze` = 0 issues; `flutter test` = 5 passing tests; `tools/.venv/bin/python tools/test_slice_sheet.py` = 3 passing slicer regression tests; `flutter build apk --debug` succeeded. Splash and Customize show the new brand art on-device; onboarding/empty-state art inspected as contact sheets (their full flows were not re-run).

## 8. Continue with Codex (when Claude's limit is over)
Open Codex on this folder — it reads this file automatically. Good next prompts:
1. "Run the app on my connected Android phone, walk every screen in section 4, compare with
   docs/reference/target_app and fix UI differences. Keep the conventions in AGENTS.md."
2. "Do the Known follow-ups in AGENTS.md section 7."
3. Images: follow docs/codex/ASSET_PROMPTS.md (one sprite-sheet image per category → slice).
4. Phase 2 (native overlay) only after the UI is approved.
Always finish with `flutter analyze` = 0 issues and update the Progress table.

### First battery Apply review invitation — 2026-11-19
- Added `modules/review/rate_dialog.dart`: shared app-icon art, pastel pink header, neutral review copy, gradient Rate now, Not now and close. No local star selection or score gating. `data/review_strings.dart` owns the copy.
- `AppReviewService` records only a successful Editor Apply (not cancelled ad/permission flows). It waits for Home tab, route transitions, existing Hide Apps sheet and Apply toast to finish (2.2 seconds), then invites once. Routing, tab changes and app resume re-check pending eligibility; navigation away postpones it. Full-screen ads and other sheets/dialogs block presentation.
- Preferences `has_applied_battery` and `has_shown_review_prompt` survive restart; dismissal never re-prompts on subsequent Applies. Rate now fully closes our dialog before `in_app_review` requests Google's sheet; unavailable/error cases leave Home usable. Google determines native visibility and API completion does not indicate a submitted rating. Settings Rate us remains a placeholder.
- Added `in_app_review ^2.0.12`; package name unchanged. All 26 Flutter tests pass (9 review tests covering success/cancellation, Home/sheet gating, dismissal/persistence, native handoff, unavailable API, navigation during availability and small-phone layout); analyze = 0 issues. Arm64 debug APK built, not reinstalled per user. Widget-rendered preview: `tools/verification/rate-dialog.png`; real native UI still needs Play internal-test/internal-sharing verification: https://developer.android.com/guide/playcore/in-app-review/test.

### Local ad config foundation — 2026-11-19
- Inspected Meowdoku's RemoteConfigService, placement keys, AdIds priority resolution, preload helper and AdService startup. Added the same three ad sections (`initialFlowAds`, `preloadAds`, `googleAdsPriority`) in a temporary local asset and a static RemoteConfigService with readiness, strict boolean gates, numeric/count helpers and one-based priority order.
- Startup loads the asset before AdService initialization. Invalid/missing sources retain the last valid config or disabled defaults. An injectable string loader allows future Firebase fetching without changing config consumers. No Firebase SDK/credentials or Meowdoku ad IDs copied. Placeholder sections remain empty pending the user's actual JSON and placement instructions; no new placements or ad behavior changes, master ads switch remains false.
- Added four config tests for bundled loading, independent gates, priority sanitization, invalid/offline fallback and numeric defaults. `flutter analyze`: 0 issues; `flutter test`: all 30 pass. No APK build/install or device verification.

### Star Hug review dialog — 2026-11-19
- User selected A / Star Hug from `docs/codex/review_variants/rate_dialog_comparison.png`. Built-in image_gen extracted/recreated its bear/star/battery art as transparent `assets/images/common/review_star_hug.png` (1429×1100 RGBA, alpha verified); exact prompt in `docs/codex/review_variants/star_hug_asset_prompt.md`. AppIcons.reviewStarHug centralizes the path; existing common folder asset registration already covers it.
- Replaced the square app-icon/header design with an overlapping full-width hero, white rounded card, stronger title/copy/action typography and closer hero-to-text spacing. Close stays inside Stack bounds and above the artwork for reliable tapping. Title, feedback copy, Rate now, Not now and close remain real Flutter widgets; once-only persistence/native handoff are unchanged.
- Compared selected concept and rendered Flutter widget at normalized component widths. First pass had small typography/extra spacing; fixed and re-captured. Evidence: `tools/verification/star-hug-comparison-v1.png`, `star-hug-comparison-final.png`, `rate-dialog.png`, `rate-dialog-bounds.json`; `design-qa.md` passes. All 26 tests pass; analyze = 0 issues; arm64 debug APK built. Not reinstalled; phone/Google Play review UI verification remains pending.

### 2026-11-20 — Reference pet catalog inspection
- User requested all pets from five categories and authorized API calls/downloads.
- Observed the already-open Choose Pet screen over wireless ADB; visible tabs WC 2026, Mid-Autumn, Pokemon. Screenshot: docs/asset-investigation/pet-current-screen.png. No automated reference-app taps.
- Local APK DEX strings identify api/v1/emoji-batteries/shimeji-categories and api/v1/emoji-batteries/shimejis on https://api.emoji-battery.tomodev.vn/. Both direct GETs returned HTTP 401 / Missing signature headers. Request/response record: docs/asset-investigation/pet-api-inspection.json. No auth material was extracted.
- APK assets contain three pet-banner Lottie animations, not a five-category pet library. Shared external package storage still contains only two ad-SDK config files. No pet asset URLs or downloads obtained. Needs supported catalog access/export; no production assets or app code changed.

### 2026-11-20 — Ad flow audit and Status Bar native layout
- Checked startup/preload sequence, configured placement gates/counts, rewarded Apply path, native visibility/refresh, and Welcome Back/app-open flow in source. Ads are enabled with Google TEST ids. No APK installed, saved preferences changed, or phone walkthrough performed.
- Status Bar customization opened from Customize now uses Home’s media native layout via the independently gated `nat_statusbar` placement (enabled, no preload), replacing `ban_editor`. Item-opened battery details keep `nat_editor` with the large layout. The old banner key remains available for config compatibility.
- Audit finding (unfixed): `AdService._loadNative` returns before removing `_nativeLoading[key]` when SDK readiness times out or placement is unavailable. If initialization later finishes, subsequent requests await the retained completed future and take an empty cache instead of retrying; use finally cleanup.
- Audit finding (unfixed): `_loadInterstitialNow` times out only its returned future, leaving its source Completer incomplete. A successful load after 8 seconds completes the abandoned source with an ad that is never shown or disposed; complete the source on timeout or track expiry and dispose late arrivals.
- Existing automated tests cover config and Apply/permission/review behavior, not real ad SDK timeout/lifecycle callbacks. Device verification of the new layout and slow/offline paths remains pending.
- Validation after the layout change: `flutter analyze` = 0 issues; `flutter test --reporter expanded` = all 34 current tests passed. No device verification.

### 2026-11-20 — Loading ads spacing
- Increased the vertical gap between the spinner and “Loading ads...” from 18.h to 26.h in `lib/app/Widgets/ad_loading_dialog.dart`; other styling unchanged. No APK build/install or device verification.
- Ran `flutter analyze`: 1 info (`void_checks`, `test/apply_permission_flow_test.dart:214:54`). Full tests: 29 pass, 7 failures in permission-flow tests. Re-running that file: 2 pass, 7 fail (first failure: Accessibility Permission still present when expected absent). Those permission/test files are concurrently changing; no unrelated edits made.

### 2026-11-20 — Loading ads spacing adjustment
- Set the spinner/text gap to 22.h at the user’s request (previously 26.h). No device verification.
- Validation: analyze 0 issues; full tests 29 pass, 7 permission-flow failures remain.

### 2026-11-20 — Home-style native for both editor entry paths
- Status Bar Custom now uses Home’s media native layout whether opened from Customize (`nat_statusbar`) or an item (`nat_editor`). Both placeholder heights are 190; production slots share Home’s existing `adMedia` factory and 190 dp height. No APK install or device verification.
- Completed validation after resume: `flutter analyze` = 0 issues; all 36 tests pass. Earlier permission test failures are no longer present in the shared workspace.

### 2026-11-20 — Welcome Back background bounds check
- Investigated reported side gaps. The existing background already filled 360×800 and 412×915 in widget bounds checks before editing, so shrink-wrapping was not reproduced and debug-vs-release behavior is unconfirmed. `adb devices -l` showed no connected device; no install or walkthrough.
- Replaced redundant inner SafeArea with SizedBox.expand: the Welcome Back body now explicitly fills its available bounds, while GradientScaffold retains system safe-area handling. Bunny/art sizes and ad lifecycle are unchanged.
- Added `test/welcome_back_layout_test.dart` to check background bounds at both portrait sizes. Need an installed-build screenshot/device observation to identify any remaining side gaps.
- Validation: `flutter analyze` 0 issues; all 38 tests passed. No device verification.

### 2026-11-20 — Reserve splash native space
- Wrapped the splash native in a fixed-height SizedBox using `AdKey.nativeSplash.nativeStyle.height` (72 real dp, matching Android’s compact native layout). Blank space exists before SDK initialization; existing shimmer/ad appears inside the same slot, so the loader no longer shifts upward when it appears. No-fill/off states also keep the reserved space. Other native placements are unchanged.
- No APK install or device verification.
- Validation: `flutter analyze` 0 issues; all 38 tests passed.

### 2026-11-20 — Welcome Back on every genuine return
- The bundled 10-second minimum-away gate hid Welcome Back on short returns; a separate 15-second gap suppressed app-open after recent full-screen ads. Set both `open_away_sec` and `open_gap_sec` to 0 and allow zero in the minimum-away config helper. Existing fallback defaults remain 10/15 seconds if keys are missing/invalid.
- Require an actual paused→resumed pair so initial/duplicate resume events do not show Welcome Back. Record whether the pause occurred during our full-screen ad; skip that return independent of dismiss/resume callback order. Removed the old one-second timer that could suppress a genuine subsequent return or clear an explicit system-screen skip. Accessibility/review skips and first-run/Welcome Back route exclusions remain.
- App-open is attempted on each eligible return; no fill, offline, consent/SDK readiness, disabled placements and premium can still prevent an ad. No device verification or install.
- Added four lifecycle widget tests: repeated short returns, resume without pause, one-time system return skip, and avoiding duplicate Welcome Back routes. Bundled-config tests assert both gates are zero.
- Validation: `flutter analyze` 0 issues; all 42 tests pass. Phone behavior remains unverified.

### 2026-11-20 — Pin icon details native to bottom
- In Status Bar Custom → Customize Icon → icon details (`/icon-settings`), moved `nat_icon` out of the scrolling settings content and into the root Column’s bottom slot. Header/preview remain above the scrollable controls. Existing large native style and ad flow unchanged; horizontal/bottom padding retained.
- No APK install or device verification.
- Ran required checks: analyze reported 27 const-expression issues; test suite could not compile several test files because concurrent localization converted string constants to translated getters while consumers still use const widgets (including existing BarLabels in icon details). No localization files or unrelated consumers modified.

### 2026-11-20 — Immediate background selection
- Background list rows now call `Get.back(result: item.id)` on tap. The existing editor return handler selects that background in its draft immediately; no separate confirmation tap is needed. Existing current-selection border, header check action, ad placement and Apply flow retained.
- No APK install or device verification.
- Follow-up: changed the editor’s “Background template” label to “Template”; updated the matching key/text in all 13 currently present locale dictionaries. No device verification.
- Validation after follow-up: analyze reports 2 issues in concurrently added `test/localization_test.dart:28` (`await` on void); test run 42 passed, 2 failed. Before the label follow-up, background-return change passed analyze and all 42 tests. No unrelated localization test changes made.

### 2026-11-20 — Interstitial top strip: nutrition_tracker comparison
- Read `nutrition_tracker/lib/app/data/services/ad_service.dart` `_showInterstitialInstance`: it awaits immersive system UI before showing an interstitial and restores edge-to-edge on dismissal/failure. Its app-open path uses edge-to-edge. No changes made to nutrition_tracker.
- Applied that format-specific system UI handling in shared `full_screen_ad_presentation.dart`: both splash and counted interstitials use immersive; rewarded/app-open start edge-to-edge; finally restores edge-to-edge, then overlays, even if show throws. AdService clears full-screen state after cleanup.
- Added a transient `setFullScreenAdShowing` platform call and native visibility flag so the battery/status-bar background, stickers, pets and island cannot draw over any full-screen SDK ad. Saved enabled preference/design and not-allowed app filtering are preserved; visibility updates also honor the flag if a battery/config refresh occurs during the ad.
- Three presentation tests cover immersive-before-show, restoration only after close, failed presentation cleanup, and app-open edge-to-edge baseline. No device evidence yet to distinguish the system-bar strip from an accessibility overlay on the reported screen.
- Validation: analyze 0 issues; arm64 debug APK built successfully (not installed). Full suite: 49 passed, 3 failures in concurrent `localization_test.dart` (short-phone permission bounds, language-confirm/RTL, nav label layout). No unrelated localization edits made.
- Targeted presentation tests: all 3 pass. No phone verification or reinstall.


### 2026-11-20 — GetX localisation for all picker languages
- Added bundled offline GetX dictionaries with 290 matching keys for English, Hindi, Spanish, French, German, Portuguese, Indonesian, Arabic, Russian, Japanese, Korean, Turkish and Vietnamese. Module copy resolves via `.tr`; parameterised icon labels/settings prompts use `.trParams`. Brand/app names, installed-app labels, asset IDs, gesture IDs and persisted design values remain stable.
- Restored the saved locale before AppStateService synchronises the native overlay; GetMaterialApp uses English fallback and Flutter SDK localisation delegates. Confirming the language persists it, rebuilds existing screens and refreshes native overlay language without applying a new design or changing the on/off switch. Arabic uses RTL; the physical status-bar preview keeps its native left/right geometry.
- Localised screen/dialog/button/toast copy, category/animation names, search chips and date-picker samples. Search accepts both English and translated category/alias names. Replaced constant display-label containers with getters so language changes do not leave stale navigation/onboarding text. Permission instructions use whole translated sentences with highlighted placeholders to allow different word orders.
- Native render payload now carries locale + translated charging label. Android caches date formatters per selected locale; charging labels fit available space. Existing designs and overlay enable state are retained.
- Translations were machine-generated from public UI copy, with manual corrections to common controls, parameter placeholders and guide sentences. They are bundled Dart maps: no translation service/network call at runtime. Native-speaker wording review remains pending. Preserved the concurrent change from “Background template” to “Template” in all locale maps.
- Added seven localisation tests: dictionary/parameter completeness, saved-locale fallback, translated catalog search, native payload, permission controls at 360×640 in all languages, live language confirmation/Arabic RTL, navigation at 360×800 in all languages.
- Validation: `flutter analyze` 0 issues; full `flutter test` 52 tests pass; `flutter build apk --debug --target-platform android-arm64` succeeded. No install, saved device data changes or device walkthrough; on-device language/font/overlay review pending.

### 2026-11-20 — Native ads below Done in Island sheets
- Added a shared `nat_isl_sheet` placement (enabled, no preload) to Setting / Island / Position bottom sheets, using the same media native layout as Home below Done. Main Island screen’s compact native remains separate.
- Capped sheets at 90% screen height, with controls in a flexible scroll area and Done/ad outside it so both stay reachable on short screens. Side-picker labels now flex/ellipsize to prevent horizontal overflow found by layout checks.
- Added layout coverage for all three sheets at heights 640 and 800: ad below Done, both within screen bounds and fixed while controls scroll, Done dismisses. No APK install or device verification.
- Validation: analyze 0 issues; all 6 sheet layout tests and the full 58-test suite pass. Earlier concurrent localization failures are no longer present.

### 2026-11-20 — Static first-frame pet UI previews
- All 32 bundled animated pet previews have separate static `_1.webp` frames. `AssetIndex.petPreviewPath` resolves these for UI-only preview use, leaving the catalog’s animated asset path unchanged for the native overlay.
- Opted pet selection slots, Add Pet on Screen’s short grid and full pet library grid into static previews through ItemThumb/ItemCard. Other catalog/pendant/sticker previews retain existing behavior. Existing frame assets reused; no images rewritten. Missing frame sets retain their original asset as fallback.
- Added an asset test that resolves every bundled pet preview, loads it and checks its codec has exactly one frame. No APK install or device verification.
- Validation: analyze 0 issues; all 59 tests passed, including first-frame codec checks for all bundled pets.

### 2026-11-20 — Explicit fixed bottom bar for icon details native
- Rechecked `/icon-settings`: its ad was already a sibling of the scrolling settings. Moved it into GradientScaffold’s `bottomNavigationBar` to make its bottom anchoring explicit. Settings remain in the body’s Expanded scroll view. Retained existing native style, placement and padding; footer SafeArea handles the system navigation inset.
- No APK build/install or device verification in this side conversation.
- Validation: `flutter analyze` 0 issues; all 59 tests pass.

### 2026-11-20 — Home-style native in Apply / Unlock sheet
- Changed `nat_unlock` from the default small native to Home’s media layout (`adMedia`, 190 dp) and matched the placeholder height to 190. Applies to the shared Get it Free / Get All Styles sheet used by Apply and item unlock. Rewarded/purchase-button flow and placement gate unchanged.
- No APK build/install or device verification.
- Validation: analyze 0 issues; all 59 tests passed.

### 2026-11-20 — Animation small native above Apply
- Added enabled `nat_animation` placement using the existing small native layout (88 dp), without preloading. Added an optional `aboveApply` slot to PreviewApplyScreen and used it on Animation so the ad stays at the bottom directly above Apply while the preview/settings scroll. Other screens retain their existing layout.
- No APK build/install or device verification.
- Validation: analyze 0 issues; all 59 tests passed.

### 2026-11-20 — Pin Get Your Pet native above Apply
- Moved `nat_pet` from the scrolling children into PreviewApplyScreen.aboveApply, matching Animation’s pinned small native slot. Placeholder is now 88 design units; real ad retains the existing small 88 dp layout. Selection slots, size control and library remain scrollable above the footer.
- No APK build/install or device verification.
- Validation: analyze 0 issues; all 59 tests passed.

### 2026-11-20 — Pet on Screen flow audit
- Added `test/pet_flow_test.dart`: six-pet cap and replacement, draft isolation, shared View More selection and route/controller lifetime, back discarding edits, pinned pet native/Apply, cancelled Apply preserving saved config, successful mocked rewarded/permission-granted Apply saving size/selection and reloading on reopen. Existing Apply permission tests cover denied/consent/guide return; existing instant-OFF tests cover pets.
- Checked every bundled pet resolves in the native payload and every sprite frame used by Kotlin exists (run 1/2/3/10, sit 11, jump 18/19, poses 38–42); disabled pets produce an empty native list.
- Findings left for follow-up: empty “+ Add” slots are painted only, with no navigation/tap action; PetController.apply returns after its toast without showing the hide-apps sheet described in AGENTS §3. No application behavior changed in this audit.
- No adb device connected; no APK build/install, device saved-state changes, native animation/device-ad verification or reference-app interaction.
- Audit validation before Christmas changes: `flutter analyze` 0 issues; all 63 tests passed.

### 2026-11-20 — Christmas pet category; retire Cute from picker
- Added all 18 local Christmas characters from `~/Desktop/data/<1..18>/<pose>.png`. `tools/pets/build_christmas_pack.py` keeps original PNGs untouched and builds right-facing alpha WebP art: walking 1/2/3/10, sit 11, jump 18/19 and extra poses 38–42. Bundled output totals 2.17 MB (18 run loops + 216 still frames); UI automatically uses static first frames. Unused climb/drag/fall frames are not bundled.
- Added Christmas asset folders to pubspec and removed Cute from visible pet categories (short picker and View More). Retained hidden Cute assets/id lookup so existing saved selections still work. Other pet categories and non-pet Cute categories remain unchanged. Added Christmas label to all 13 language dictionaries.
- Expanded the pet-flow audit assertion to check Christmas has 18 entries, Cute is absent from picker, and legacy Cute ids still resolve. Existing asset/payload tests check static thumbnails and every native pose for the new pets.
- Validation: `flutter analyze` 0 issues; all 63 tests pass. No device connected; no APK build/install or native playback verification.

### 2026-11-20 — Search/Favorites pinned Home-style ads; Home Enable spacing
- Moved Search’s native out of Discover’s scrolling content into the scaffold bottomNavigationBar. Changed `nat_search` to Home’s media style (190 dp). Added enabled `nat_favorites` placement with the same layout and footer on Favorites. Both footers sit outside conditional content, so empty/no-results states still show their ad slot; normal ad availability/failure/premium gates remain. SafeArea handles the navigation inset.
- Per follow-up clarification, reduced padding above Home’s Enable/Disable emoji battery card from 12.h to 8.h (4 design units). Card dimensions and shell spacing unchanged.
- Two layout tests cover Search discover/scroll/results/no-results and Favorites empty/populated/cleared, asserting a single Home-style native stays in the bottom footer. No APK install or device verification.
- Validation: analyze 0 issues; both footer layout tests and the full 65-test suite pass.

### 2026-11-20 — Slightly smaller ad-loading spinner
- Reduced the Loading ads screen spinner from 50.r to 46.r in both dimensions. Stroke width, text and 22.h gap unchanged. No APK build/install or device verification.
- Validation: analyze 0 issues; all 65 tests passed.

### 2026-11-20 — Loading screen behind interstitial; editor ad on icon return
- Counted interstitials now keep the Loading ads route mounted while the SDK ad is presented. Cleanup runs after dismissal/failure/timeout; caller navigation proceeds afterward. Loading route uses no transition and removes its own tracked route rather than popping whichever dialog happens to be on top. The initial frame is allowed to paint before presenting the ad; no extra timed delay added.
- Counted load/presentation is treated as a single busy flow for review/app-open guards. Both native and banner resume handlers skip refresh during that flow or while an SDK ad is still showing, as well as just after close. This handles resume arriving before the dismiss callback and avoids behind-screen shimmer/height changes caused by that refresh.
- Completing the 8-second interstitial timeout now completes the source Completer, so late successful loads are disposed rather than abandoned (fixes the earlier late-interstitial audit issue). Load/show exceptions clear the loading route and let navigation continue.
- Returning from icon customization (Done or back) increments the editor native revision, replacing its ad widget so a fresh visible request is made without restarting the editor/draft.
- Added three loading-route tests (lifetime, blocked underlying scroll/navigation ordering, error cleanup, exact-route removal) and two editor return tests (Done/back refresh plus saved draft retention). No APK install or device verification.
- Validation: analyze 0 issues; all 70 tests pass, including five new handoff/editor-return tests.

### 2026-11-20 — Remove Welcome Back page transition
- Set `/welcome-back` to `Transition.noTransition` with `Duration.zero`, removing the page entrance/exit animation on background return. Existing bunny, sparkles and loader animations and app-open timing remain unchanged.
- Validation: `flutter analyze` 0 issues; all 70 current tests pass. No APK build/install or device verification for this change.

### 2026-11-20 — Rewarded and app-open match interstitial presentation
- User clarified the recurring background issue was rewarded; requested checking app-open too. Rewarded now runs inside the same persistent Loading Ads route and immersive host mode as counted interstitials. Its loader stays until dismissal, reward outcome remains earned/dismissed/unavailable, and errors/no-fill clear the loader without blocking Apply.
- App-open now uses immersive mode too, retaining Welcome Back behind the ad and closing Welcome Back after dismissal. Its entire load/show phase shares the busy guard, avoiding duplicate full-screen presentation/inline resume refresh during that phase.
- All full-screen SDK instances now await `ad.setImmersiveMode(...)` before `show`, in addition to setting Flutter’s host mode. SDK presentation errors dispose the ad and restore overlay/system UI; app-open errors let Welcome Back finish.
- Five mocked SDK flow tests cover rewarded earned/early-dismiss/show-error/unavailable behavior and actual WelcomeBackView → app-open → Home ordering; they assert SDK immersive configuration completes before show and inline refresh is suppressed during the ad. Analyze 0 issues; all 75 tests pass. Arm64 debug APK built and installed on OPPO CPH2127 (468efcd0); no data cleared or saved preferences edited.
- Read-only capture of the old installed app-open ad showed a pink 72-pixel host strip above it (`tools/verification/app-open-top-strip-before.png`). After install: splash interstitial displayed without the overlay; closed via its SDK X, returned Home, then performed one Home/background/return cycle. App-open loaded after Welcome Back; no pink host strip or battery/pet overlay appeared over it (`app-open-immersive-after.png`). SDK retains a black top area on this device; Android reports IMMERSIVE_STICKY/HIDE_NAVIGATION. Closed via Continue to app and verified Home plus battery/pet overlay restored (`app-open-return-home.png`). Native validator tooltips were dismissed; no ad CTA tapped.
- Accessibility remained bound with no crashed service after reinstall, so no off/on toggle was needed. Rewarded was verified with mocked SDK callbacks, not watched on the phone; no Apply or configuration save performed.

### 2026-11-20 — Persistent rewarded pet positions; remove size card
- First pet position is free. Other empty positions show a lock and open the existing reward/purchase sheet with the heading “Unlock new position”. A free Add position opens the full library. Reduced icon-to-label spacing from 6.h to 2.h and tightened label line height. Removed the Pet size card; saved/default native size is retained.
- Shared UnlockSheet accepts a custom title and a reward-required mode. For permanent positions only, earned rewards permit unlock; early dismissal, no-fill, unavailable SDK and sheet cancellation do not grant it. Purchase remains the existing coming-soon placeholder. Apply/item unlock fallback behavior is unchanged.
- Saved zero-based position ids in SharedPreferences `unlocked_pet_positions`, always including position 0. Unlock order is retained so unlocking an earlier visual position does not move a pet already in a later position. Unlocks survive cancelling the draft and reopening. Premium users can use all six positions. Existing selected pets do not grant unpaid slots; excess pets are omitted in the editor draft, while the applied overlay changes only on Apply.
- Both short library and View More use the controller’s capacity gate; adding past current capacity offers the next locked position and adds the pet only after a successful unlock. Added copy for all 13 picker languages.
- Tests cover initial one-free/five-locked state, missing size control, Add navigation/spacing, reward earned/dismissed/unavailable, purchase placeholder, persistence for a nonsequential position, no free grants from older selections, and library bypass prevention. Existing Apply/instant-OFF tests remain green.
- Validation: `flutter analyze` 0 issues; all 79 current tests pass. No APK build/install or device verification.

### 2026-11-20 — Further reduce Loading Ads spinner
- Reduced spinner diameter from 46.r to 40.r and stroke from 5.r to 4.r. Text and 22.h spinner/text gap retained. No APK build/install or device verification for this adjustment.
- Validation: analyze 0 issues; all 79 tests pass.

### 2026-11-20 — Show app-open after Accessibility settings
- Replaced requestPermission’s explicit skipNextAppOpen with an Accessibility-return marker. On the next genuine background return, refresh permission first, allow the granted How-to-enable guide to close/unblock Apply, then show Welcome Back and its existing app-open flow. First-run guide paths already return to Home and use the same ad handoff.
- An initial/duplicate resume does not consume the marker; own-ad returns still cannot chain app-open. Explicit native-review skips remain supported. Returning without enabling permission still shows Welcome Back but leaves Apply’s guide available underneath.
- Four new navigation tests exercise first-run vs Apply and enabled vs not enabled, asserting the guide closes before Welcome Back when granted and does not get stuck beneath it. Existing generic resume/skip tests also pass. No APK install or device settings/saved-state changes.

### 2026-11-21 — Copy-ready ad placement workbook
- The first attached New Android App Metadata workbook contained store-listing metadata only. User supplied Android Ads Placement Sheet [NEW].xlsx afterward and selected Coin Identifier’s first ADs (1.1) section, rows 42–107, as the actual reference. No source workbook modified.
- Created one Emoji Battery Customize worksheet matching its eight columns: No., Ad Type, Ad Name, chars, ID, Description, UI, Note. Three merged-group rows per placement use the user-requested `_hi1`, `_hi2`, `_all` suffixes. Startup native names count from Splash: `1_nat_spl`, `2_nat_ob`, `3_nat_ob`, `4_nat_full_ob`, `5_nat_ob`; language placements remain separate.
- Covered all 43 currently used placements with 129 unique names. Excluded the retired `ban_editor` placement. Copied no Coin Identifier App ID or unit IDs; new App id / ID input cells remain blank. Notes state that three-ID runtime fallback is still unwired; no app implementation was changed. Copy range A2:H133; supporting notes are outside the table in J3:J9.
- Output: `outputs/emoji-battery-ad-flow-2026-11-21/Emoji Battery Customize Ad Flow.xlsx`. Authored/exported with artifact-tool; rendered source first-version layout and output top/bottom/notes. Verified all character-count formulas and cached results, a temporary name-edit recalculation, zero formula errors, all three suffixes per group, no duplicate names and no copied publisher IDs in the exported XLSX. No Flutter build/test/device actions for this spreadsheet task.

### 2026-11-21 — RevenueCat SDK packages only
- User requested purchase packages for RevenueCat beta work and confirmed SDK packages only. Added `purchases_flutter` and `purchases_ui_flutter`, both pinned to 10.10.0, with their resolved lockfile entries. No SDK initialization, keys, product ids, entitlement changes, purchase/restore flow or paywall UI added.
- Android MainActivity now extends FlutterFragmentActivity, required by RevenueCat UI. Existing overlay channel, native ads and system UI hooks retained.
- Both latest 11.0.4 and 10.10.0 initially failed Android AAR metadata validation: the existing dependency graph resolved Lifecycle Compose 2.11.0, requiring API 37 / AGP 9.1. Pinned only runtime-compose and viewmodel-compose (including Android variants) to 2.9.4 in the app Gradle file to preserve current API 36 / AGP 8.11.1. Revisit these pins when upgrading the Android toolchain.
- Validation with final SDK versions: `flutter analyze` zero issues; `flutter test` all 83 pass; arm64 debug APK build successful after the compatibility pins. No installation or device/purchase verification performed. RevenueCat dashboard and runtime setup are still required for purchase testing.

### 2026-11-21 — Meta, Unity and AppLovin mediation scaffolding
- Added the three requested Android AdMob adapters, matching nutrition_tracker's pinned versions: facebook 6.22.0.0 (Audience Network SDK 6.22.0), applovin 13.6.4.0 (SDK 13.6.4), unity 4.20.0.1 plus Unity SDK 4.20.0. Kept this project's classic GMA SDK; nutrition_tracker's Next-Gen SDK exclusions were intentionally not copied. Existing RevenueCat Lifecycle pins preserved.
- Dependency report confirms all adapters and SDKs resolve alongside one classic play-services-ads version, 25.5.0. No manual SDK initialization or hardcoded consent grants added; existing UMP-before-MobileAds sequence retained. No production account credentials copied from another app.
- Updated the ad-flow workbook with a mediation setup section at A136:H151, blank network inputs and remaining dashboard/testing steps. Meta and new Unity setup use bidding; AppLovin supports bidding/waterfall according to format. Small/compact Meta native placements need Native Banner mappings because those layouts omit MediaView. Sources are Google's official Android mediation guides, linked beside the setup fields. Main placement copy range remains A2:H133 with 129 tier names; three-ID runtime fallback remains unwired.
- Network account setup/partnerships, real app/unit IDs, dashboard mappings, consent partner configuration, US opt-out propagation, app-ads.txt and source testing remain before live serving. Google TEST IDs remain enabled. No device install or live-network test performed.
- Validation: flutter analyze zero issues; all 83 tests passed; arm64 debug APK built successfully. Workbook exported, character formulas recalculated, zero formula errors; mediation layout rendered and reviewed.

### 2026-11-21 — Hide Welcome Back when ads are off
- Root cause: the lifecycle observer always pushed Welcome Back; the ad-enabled check happened later inside the page's app-open request. Added the existing willShow(appOpen) gate before navigation, respecting adsEnabled, Android support, premium and the open_ad placement flag without requiring SDK readiness.
- Accessibility returns still refresh permission and allow the guide to close while ads are disabled. Both normal and Accessibility return paths use the same navigation gate. Master switch value left unchanged.
- Added disabled/unsupported and disabled-placement regression cases; expanded Accessibility tests across ads enabled/disabled, permission granted/not granted and first-run/Apply entry paths. Enabled-flow tests explicitly simulate supported ads instead of relying on the old ungated host behavior. No device install or verification.
- Validation: flutter analyze zero issues; all 89 tests passed.

### 2026-11-21 — Wire placement priority and sequential unit fallback
- Checked nutrition_tracker's googleAdsPriority map, AdIds ordering and sequential native/interstitial/rewarded/app-open loaders. Added explicit `[1,2,3]` priorities for all 44 existing AdKey entries, including nat_ob_full. Existing on/off, preload and count values retained.
- Replaced the five format-wide real-ID placeholders with three blank IDs per placement in AdIds.realByPlacement: `[hi1,hi2,all]`. forPlacement applies the remote one-based order, ignores invalid/out-of-range/blank/duplicate entries and appends remaining IDs, matching the reference. Google test mode remains active; its repeated test IDs are deduplicated to one request.
- All native, preloaded native, banner, splash/count interstitial, rewarded and app-open loaders now consume the ordered IDs. A load failure advances to the next unit; the first success stops the chain. Attempts share bounded waits; bridge exceptions and hung requests become failures, and late successes are disposed. Exhausted chains continue without an ad. Reward/app-open wait loops do not restart an exhausted chain repeatedly in the same flow.
- Native preload state is released in finally, including failure/no-fill; a later visible slot can retry instead of waiting forever on a stale preload future. Banner requests use generation checks to dispose stale results after resume/unmount. Existing full-screen presentation/navigation behavior retained.
- Added ordering/stop/no-fill/timeout/late-result tests and mocked SDK bridge coverage for native, banner, counted interstitial, rewarded and app-open, plus native preload failure then visible retry. No production IDs entered, device installation or live-network verification. The previously exported workbook's unwired-fallback note is historical; app wiring is now present.
- Validation: flutter analyze zero issues; all 113 tests passed; arm64 debug APK built successfully.

### 2026-11-21 — Import available sheet IDs; keep future tiers blank
- Read Chrome's live Android Ads Placement Sheet [NEW], Emoji Battery Customize tab (gid 1293319024), and exported a read-only snapshot. Source: https://docs.google.com/spreadsheets/d/1aoaAGjXGHQxIwn7ZINguo4N1XLPjWpQvziv88y6wb3o/edit?gid=1293319024#gid=1293319024 . No changes to the shared sheet.
- Imported all 22 non-empty `_all` native IDs into index 3 of AdIds.realByPlacement. Both high-tier slots remain blank, as do placements without IDs. Checked every imported ID against the snapshot with no duplicates or additional production IDs. Mapped sheet names by their placement descriptions: 5_nat_full_ob → nativeObFull, 3/4/6_nat_ob → OB1/2/3, 2_nat_lang / 2_nat_lang_sel → language slots, nat_sett → nativeSetting. Existing runtime/config keys retained.
- Sheet AdMob app ID is blank; kept useTestIds=true and the Google test app ID. Production IDs are stored but not requested in test mode. No device installation or live ad requests.
- Regression tests verify ['', '', all] requests the all ID directly with no blank-tier requests/waits; filling high tiers later restores hi1→hi2→all order. All-empty slots return unavailable without issuing any request. Analyze zero issues; all 115 tests passed.

### 2026-11-21 — Firebase Remote Config with offline fallback and live updates
- Added firebase_remote_config 6.7.1 and its resolved interface/web dependencies alongside the existing Firebase core setup. One app-specific parameter: EMOJI_BATTERY_CUSTOMIZE, JSON containing the existing three sections. main loads bundled defaults, then validated SharedPreferences cache and Firebase activated cache; it does not await network fetch. Default JSON remains assets/config/remote_config.json.
- Added FirebaseConfigSource behind a mockable RemoteConfigSource boundary. Fetch timeout 8 s, regular minimum fetch interval 1 h, onConfigUpdated subscription activates matching-parameter changes immediately (bypassing the fetch interval). Resume requests a refresh; SDK handles real-time foreground reconnection. No polling timer or claim of guaranteed zero network latency.
- Remote JSON must contain recognized object sections; known flags, priorities and counts/waits are validated. Missing fields inherit bundled defaults; explicit false remains false. Invalid responses retain the running config and last-good disk cache. Initial offline launches work with bundled defaults; subsequent offline launches restore last validated overrides. Removing the published parameter restores bundled defaults on an update.
- ValueNotifier revisions notify the running ad flow. AdService cancels stale requests and discards cached natives/rewarded/interstitial/app-open; listeners drop native/banner views and request enabled placements with the latest ordering. Enabled preloads restart after invalidation. Late callbacks are disposed and cannot repopulate caches. Config changes do not close an SDK full-screen ad already showing; new loads/triggers use updated values. Tests now explicitly dispose registered GetxServices, since Get.reset alone clears their registration without onClose.
- Welcome Back cancels its intro timer and closes if app-open is remotely disabled before presentation. Existing full-screen onboarding ad pages skip when disabled; enabling does not insert a new page mid-sequence. Setup and limits documented in docs/REMOTE_CONFIG.md. AdIds master/test mode and blank-tier behavior unchanged.
- Added fake-backend coverage for first-install offline defaults, cached offline config, nonblocking fetch, live activation/notification, persistent last-good config, malformed values, unrelated shared-project keys, deletion fallback and resume refresh. Mocked ad bridge checks verify cancel/late-result cleanup, priority changes and cached-native invalidation; a widget regression covers live Welcome Back disable.
- Validation: flutter analyze zero issues; all 128 tests passed; arm64 debug APK built successfully. No Firebase console parameter created/published, installation or publish-to-device delivery test performed. User needs the key and JSON value for console setup.

### 2026-11-21 — Ad-free ASO feature-test release
- User requested ads stopped and a release build in Downloads for ASO feature testing. Set AdIds.adsEnabled=false. main sets NativeAdCard.showPlaceholders from the master switch, hiding native/banner placeholder cards too. Existing Welcome Back/onboarding ad gates stay off; Remote Config cannot override the compiled master. Stored IDs/test-mode selection and feature/unlock/permission flows retained.
- Built a universal release APK (arm64-v8a, armeabi-v7a, x86_64), applicationId com.emoji.battery.and.icon.changer, version 0.1.0+1, minSdk24 / targetSdk36. Uses the project's existing debug signing for test distribution; no signing setup changed.
- Copied to /Users/jeet/Downloads/Emoji-Battery-Customize-ASO-No-Ads-2026-11-21.apk. Release size approximately 134.9 MB. APK v2 signature verifies, manifest package/architectures checked, copy SHA-256 matches the built APK. No device install, saved-state changes or upload.
- Validation: flutter analyze zero issues; all 128 tests passed; flutter build apk --release succeeded.

### 2026-11-21 — Remote Config key renamed
- User specified EMOJI_BATTERY. Updated RemoteConfigService.parameterKey, setup documentation and current AGENTS status/next steps. The Firebase source uses this constant for defaults, reads and real-time update filtering; JSON structure and offline fallback behavior are unchanged. Historical notes retain the earlier key for context.
- Ads remain disabled. No Firebase console changes, APK rebuild or device install; the existing Downloads APK predates this source change.
- Validation: flutter analyze zero issues; all 128 tests passed.

### 2026-11-21 — Remove adsEnabled build flag
- Removed AdIds.adsEnabled as requested. AdService.supported now checks Android only; SDK readiness, premium and Remote Config placement flags still gate requests/shows. useTestIds=true remains the sole build switch (Google test IDs); false selects configured live IDs. Set placement flags false in initialFlowAds to disable ads remotely.
- Removed main's dependency on the deleted flag; diagnostic native/banner placeholders remain hidden in distributed builds. Updated current setup/handoff notes and the unsupported-platform return test description. Historical build records retain their original settings.
- Validation: flutter analyze zero issues; all 128 tests passed. No APK rebuild, install or Firebase console changes; the prior Downloads ASO APK remains ad-free and unchanged.

### 2026-11-21 — Rename test-mode switch
- Renamed AdIds.useTestIds to AdIds.isTestMode at the user's request, including ID selection and current setup/handoff documentation. Value stays true; behavior is unchanged. No compatibility alias or additional switch added. No APK rebuild or installation.
- Validation: flutter analyze zero issues; all 128 tests passed.

### 2026-11-21 — Stable onboarding controls after native failure
- User clarified that a failed onboarding native must leave blank space and keep Next fixed, while a native already disabled in config must reserve no ad slot. Added NativeAdCard.reserveSpaceOnFailure (default false) and enabled it only for onboarding bottom natives. Loading and failed slots have the same native-style height (216 dp); failed slots remove shimmer/card chrome. Configuration/premium gates still collapse the slot.
- Onboarding footer observes per-page config and config revisions before building its native; disabled/unsupported slots use only normal bottom padding, allowing the art/text area to fill the remaining screen. The separate full-screen onboarding native keeps its own nat_ob_full gate and pager behavior.
- Added AdService.isSupported as the instance platform boundary for native-card widget checks, allowing mocked inline loading in layout tests without changing production Android support. Tests compare Next's exact bounds before/after failure at 360×640 and 360×800, and cover config-off/full-screen independence, different flags on consecutive pages and unchanged collapse-on-failure elsewhere.
- The full-screen onboarding countdown controller previously initialized lazily: leaving before its ad loaded could create a ticker during dispose and throw. Initialize it in initState so early-close cleanup is safe.
- Full-suite checks found the current source isTestMode=false; preserved that setting. Updated older ad tests to handle either compiled mode and use explicit mocked unit IDs for presentation tests, so missing live rewarded/app-open IDs cannot break test fixtures. No actual SDK/network requests, APK rebuild or device install for this change.
- Validation: flutter analyze zero issues; all 133 tests passed. Layout verified by widget bounds; phone verification pending.

### 2026-11-21 — Wait for full-screen onboarding load, six-second visible limit
- Root cause: OnboardingFullAd loaded as soon as onboarding mounted, stored a failure while off-screen and immediately skipped when the user entered the page. Entering now retries an off-screen failure once and blocks leaving until the visible attempt returns or reaches its deadline.
- A separate 6-second timer starts only when adActive becomes true, not during off-screen preload. Failure/no-fill/exception skips promptly; a still-pending request skips at the deadline. A successful ad cancels this wait and retains the existing 3-second display countdown. Leaving/unmounting cancels the visible timer; generation checks dispose late results and protect against stale skip callbacks after config changes.
- Added six timed pager tests: visible load/failure, off-screen failure then retry, full six-second budget after long off-screen preload, late-success disposal, leaving/closing and SDK exceptions. Tests use mock futures and never request network ads. Current ID/mode/config values retained. No APK rebuild/install or device walkthrough.
- Validation: flutter analyze zero issues; all 139 tests passed. Phone verification remains pending.

### 2026-11-21 — Block onboarding swipe bypass of the full-screen ad
- User reported the page still skipped. Added a real gesture regression (fast long fling from onboarding page 2); it failed against the prior code because an in-progress PageView gesture could carry past the ad while the overlay's load gate was still blocking. Earlier tests jumped directly to the ad and missed this transition path.
- Added a PageScrollPhysics boundary at the ad page while adCanLeave is false. It clamps the existing drag/fling at that page and prevents swiping back during the hold. It switches to normal PageScrollPhysics once a result/timeout/countdown unlocks navigation. Switching physics type is necessary because Scrollable only refreshes its position for physics type/parent changes, not a changed boolean on the same physics class. Pages already past the ad stay usable after config updates.
- Verified the formerly failing fling regression and added rapid consecutive Next calls during transition. The existing failure/retry/six-second/late-result tests still pass. No timing or ID/config changes.
- Read-only device checks found the connected TECNO app and an existing Flutter run --machine debug session. No install/restart, saved-preference edits or phone walkthrough performed. A full hot restart is needed when checking changed onboarding initialization, rather than relying on retained widget/controller state.
- Validation: flutter analyze zero issues; all 141 tests passed.

### 2026-11-21 — Match Ad badge to the button gradient
- Replaced the shared native_ad_badge_bg solid fill with the same ad_cta_start → ad_cta_end left-to-right gradient as native buttons. All six native layouts share this drawable. Updated Flutter _AdBadge to AppGradients.brand for matching diagnostic/native/banner placeholders. White text, dimensions and corner geometry retained.
- No ad loading, placements, mode or native overlay behavior changed. No device installation; packaged Android drawable changes need a rebuilt/relaunched app to appear.
- Validation: flutter analyze zero issues; all 141 tests passed; Android :app:processDebugResources succeeded.

### 2026-11-21 — Exit sheet with on-demand native ad
- Replaced main/widgets/exit_dialog.dart and showExitDialog with exit_sheet.dart and showExitSheet. Layout follows the supplied reference: dimmed background, rounded white top corners, drag handle, large native above the centered exit question/body, two actions at the bottom. Per user override of the reference: outlined Exit on the left, highlighted brand-gradient Back to App on the right. Removed the old logout icon and dialog-scale animation.
- Sheet height capped to 90% of the viewport; ad/copy scroll if needed while action buttons remain available. Physical left/right order is retained in RTL while labels keep localized text direction. Added Back to App translations for all 13 languages. Optional fitLabel on the shared button widgets is enabled only for these actions so long translations fit narrow screens; defaults elsewhere unchanged.
- Added nativeExit/nat_exit with existing large native layout (284 dp), three blank hi1/hi2/all ID slots, initialFlowAds=true, preloadAds=false and priority [1,2,3]. No other unit IDs reused. NativeAdCard requests only when the sheet becomes visible; failure/off config never blocks Exit/Back. A real unit ID must be supplied for live serving; existing mode is unchanged.
- Main handleBack still selects Home from other tabs; on Home it opens the sheet. Guarded concurrent back calls so sheets cannot stack. Exit returns true and calls SystemNavigator.pop; Back to App, outside tap, swipe/system dismissal return false and remain in the app.
- Added nine sheet tests covering structure, placement/style/no-preload, button positions and outcomes, repeat-back dismissal, no-fill, and 320×640 with larger text in English/German/Arabic/Russian. No SDK/network requests, APK rebuild or device install. Validation: flutter analyze zero issues; all 157 current tests passed (including concurrent SDK work).

### 2026-11-21 — Return to Settings after applying Language
- Root cause: LanguageController.fromSettings was a getter over Get.arguments. Those arguments describe the current global route and can change during save, locale rebuild or another presentation. Confirmation re-read the flag after awaits, saw false and routed to onboarding.
- Captured entry mode on controller initialization (lazy snapshot also supports direct controller construction), and retained that decision throughout confirmation. Settings entry returns with Get.back; first-run still uses onboarding. Hint/preload gates share the stable flag. Guarded overlapping confirmation calls.
- Added three route tests using the real LanguageBinding: arguments cleared after entry, arguments cleared while confirmation is saving, and unchanged first-run onboarding. Both Settings cases reproduced the bug before the fix, then passed afterward. Existing persistence/Arabic RTL/localization checks also pass. No APK rebuild/install or device saved-state changes.
- Final validation after concurrent paywall test edits settled: flutter analyze zero issues; all 169 tests passed.


### 2026-11-21 — Returning-launch paywall over Home

User reported Splash reappearing on paywall close. Splash previously awaited the paywall before replacing itself with Main. Returning launches now replace Splash with Main using `showAppOpenPaywall`; Main presents the paywall from `onReady` after its first frame, then requests notification permission after the paywall finishes. Onboarding does not supply the flag, so its first session has no automatic paywall. Premium and Remote Config gates remain in effect. Added four widget routing regressions in `test/paywall_launch_flow_test.dart`. Device installation/walkthrough not performed.

Validation: `flutter analyze` reports no issues; full `flutter test` suite passes all 169 tests. The four launch-flow tests also pass after final lint cleanup.


### 2026-11-21 — RevenueCat app-language override

User reported paywall translations missing on the phone. Read-only checks found Hindi saved in app prefs while Android used en-US. Chrome inspection of the supplied paywall’s published version confirmed all 13 locales were present. SubscriptionService previously configured RevenueCat without a locale and LanguageController only changed GetX/native-overlay locale. Added saved-language override at RevenueCat configuration, serialized runtime synchronization on language confirmation and before paywall presentation, and invalidation of offering caches/pending results and pending warm-up mounts when locale changes. Explicit en-US/pt-BR mapping matches dashboard variants. No RevenueCat dashboard changes or purchases. Added locale-channel/cache regressions. Validation in progress.


### 2026-11-21 — Inline premium loading / OPPO run

User also reported a blank paywall after tapping the crown and requested nutrition_tracker’s loading behavior, then selected OPPO for execution. Read that app’s preloader, warm-up, and Settings loader code. Crown and Settings now show a small inline icon spinner during shared configuration/offering preparation, disable the tapped entry while pending, and navigate only after an offering exists. Existing Splash placement preloading and duplicate-presentation gate remain. Get All Styles retains its loading-card behavior. Updated both RevenueCat packages from 10.10.0 to nutrition_tracker’s 10.18.1 to select hybrid composition for Android native paywall/warm-up rendering. Added three widget regressions covering crown/Settings deferred navigation, duplicate calls, and no-offering recovery. First upgraded Android build failed with stale Kotlin MapHelper references; cleaning only the purchases_ui_flutter Gradle module resolved the plugin cache before rebuilding. OPPO serial 468efcd0 (CPH2127) is the selected device; it did not have this package installed. No further TECNO interaction after user selected OPPO.

Follow-up: user confirmed localization working on OPPO, but blank native creation remained despite cached offerings/inline fetch loaders. Added `PaywallFrameWaiter.kt` (battery_overlay method `waitForPaywallFrame`): observe the attached RevenueCat view’s first draw and frame commit, with an 8 s deadline. The `/paywall` route is now non-opaque; while it mounts, Home/Settings continues painting below a nearly transparent (0.001 alpha, to permit native drawing) paywall. Once Android confirms the frame, reveal the same mounted view, clear the caller’s spinner and start the delayed X timer. No second view is created during reveal. Failure returns to the prior page. Added render-gating/close-delay regression; entry tests now hold a native-render gate separately from offering completion. Analyze clean, 11 targeted tests pass, arm64 debug APK built; OPPO recheck/full tests in progress.

Final OPPO verification: initial 0.001 staging alpha was too low for native frame delivery and timed out. Increased to 0.01 (above Android’s effective alpha rounding threshold), requested a follow-up invalidation for frame-commit delivery, and added focused native `PaywallFrame` logs. OPPO then found/drew/committed the native view and revealed the Hindi paywall: cold auto show at 19:02, crown at 19:02:46→19:02:48, Settings at 19:03:56→19:03:58. Screenshots show Home during preparation and the Settings-card spinner before the rendered Hindi paywall. X returned directly to Home/previous screen. No purchase attempted. Added a release keepnames rule for the RevenueCat native view identified by the readiness bridge; release APK/timing not verified. Final debug build installed on OPPO. Full suite: 178 tests pass; analyzer clean.


## 2026-11-23 — Premium splash loading message and startup order

- Splash shows translated `Loading…` while the initial RevenueCat purchase check is pending and while premium is active, replacing the advertising notice for subscribers. Native content stays absent in both states; its existing fixed-height slot keeps the loader stable.
- Splash now waits for that check before starting the ad SDK or navigating. Premium skips the splash interstitial and next-screen native preload. Free users retain the normal ad flow after the check. The two-second minimum splash animation is retained; a slow purchase check can extend startup.
- SubscriptionService.init now returns the same initialization future to all callers, so waiting cannot bypass a check already in progress. Existing SDK error handling and customer-info timeout remain in effect.
- Added two delayed-check widget regressions covering actual splash copy, absence of native while checking, blocked navigation/ad startup until completion, and paid/free ad calls and Home navigation.
- Validation: flutter analyze — no issues; flutter test — all 182 pass. No APK build/install or device/purchase test performed.


### 2026-11-23 — Paywall close X on right

Moved the embedded paywall host’s close X from `left: 12.w` to `right: 12.w` at the user’s request. Physical right positioning also keeps it on the right in RTL. Existing top inset, size, render gate, delay and close behavior are retained. No dashboard edit, APK rebuild or device install. Validation pending.


### 2026-11-23 — Stable full-width paywall / renewal disclosure

User reported the hero initially appears narrow and then fits the screen, and requested nutrition_tracker’s final subscription note. RevenueCat hero properties were already Fill width/background Fill with fixed height, so those approved design properties were retained. The native readiness check had accepted any nonzero view width. It now requires window-width measurement, no pending layout in the native subtree, and three unchanged draws before frame commit/reveal, and excludes off-screen warm-up views still being detached. Seven screenshot frames on the earlier installed build did not capture the narrow intermediate image (sampling about 0.9 s apart), so the exact reported transient was not visually reproduced before the change.

Read nutrition_tracker’s `PaywallStrings.autoRenewNote`: “Your subscription renews automatically. Cancel anytime in your account settings.” Replaced only the existing short renewal line in RevenueCat, translated in the existing 12 extra locales. English/Hindi previews checked; line wraps above Terms/Privacy. Published the change and verified Published Version with the updated copy (no product or price edits). Browser proof: `/tmp/paywall-disclosure-published.jpg`. New arm64 debug APK built; OPPO installation and final verification in progress.

Final validation: `flutter analyze` has no issues, all 182 Flutter tests pass, arm64 debug build succeeds and is installed on OPPO CPH2127. Android logs confirm stable 720×1600 native layout before reveal for app-open and crown. Device screenshot confirms top-right X and the new two-line English renewal note above Terms/Privacy. No narrow intermediate frame observed in this check; original transient was not captured reliably enough for frame-by-frame comparison. Art/products/prices unchanged; no purchases attempted. Proof saved under `tools/verification/paywall-polish-oppo-2026-11-23.png` and `paywall-disclosure-published-2026-11-23.jpg`. Release and other-language device checks remain pending.


### 2026-11-23 — Settings premium card Arabic layout
- Fixed the premium card shown in the supplied English/Arabic screenshots: replaced physical left-only text padding with directional start padding, so Arabic text has the same 18.w inset on the right. Mirrored the artwork panel’s inner rounded edge using directional corner radii, removing the exposed gradient strip beside its outer edge in RTL.
- Kept card/artwork sizes, colours, copy and paywall/loading behavior. No APK install or device verification.


### 2026-11-23 — Await full-resolution paywall workflow images

User still observed the hero resizing after the earlier full-width-container gate. A short-lived native pixel-sampling experiment was tried, failed device readiness, and was removed entirely (no screenshot/pixel sampling remains). The first cache preloader only inspected Offering components; the installed paywall uses RevenueCat workflows, so that path incorrectly treated missing components as image-free. Final implementation resolves the offering’s workflow with RevenueCat’s SDK, collects its screen image assets, and awaits Coil SuccessResult for full-resolution loads in RevenueCat’s own PaywallImageLoader before pushing /paywall. Legacy component/template offerings retain asset collection as fallback. Workflow unavailability cannot silently pass as image-ready. Eight-second preparation timeout/failure leaves the current screen; crown/Settings loaders stay active. Native full-width layout must then remain stable for 500 ms before frame commit/reveal.

Added a SubscriptionService image-preparation seam and entry regressions that hold offering, image-preparation, and native-render futures separately; failed images leave Home with loader cleared. Android SDK 10.29.0 / Coil 2.4.0 direct dependencies match Flutter RevenueCat 10.18.1; internal APIs are explicitly pinned and must be reviewed on SDK upgrades. New debug build installed on OPPO; verification in progress.
- Validation: `flutter analyze` 0 issues; full `flutter test` all 183 tests pass.


## 2026-11-23 — Keep ad presentation under one Recent Apps entry

- User clarified the reported two windows are two cards in Android Recent Apps. Compared nutrition_tracker's current Android host, manifest and local ads plugin; its current source also has an empty MainActivity affinity and does not contain a separate ad-task/Recents fix to copy. No nutrition_tracker files changed.
- Removed MainActivity's empty taskAffinity so it inherits the same application default as the SDK ad activities. This allows ad intents using NEW_TASK to reuse the app task instead of preferring a separate affinity. Added a merged AdMob AdActivity declaration with excludeFromRecents=true as a fallback for a separate ad-root task. Kept main singleTop and the SDK theme, configChanges and exported=false settings. No runtime task deletion or hiding of the main app card.
- Android :app:processDebugManifest succeeded. Parsed the merged manifest to verify both activities inherit the default affinity, the ad Recents exclusion is true, and SDK attributes remain intact. flutter analyze: no issues. Full flutter test: 182 passed, one unrelated paywall_close_delay_test first-frame/reveal assertion failed (expected transform x=0, observed staged x=-799.67); a focused repeat was requested after Android compilation finished.
- No APK installation or ad walkthrough performed; connected phone had no active Emoji Battery task available to inspect. Rebuild/install and device verification remain necessary.
- Focused follow-up: flutter test test/paywall_close_delay_test.dart passed all 4 tests after Android compilation completed. No paywall code/tests changed for this fix.

Final follow-up: an opening-frame burst captured the old opacity-staged hero changing scale after reveal despite successful image caching. Replaced opacity staging with off-screen translation: the native view remains at full size and opacity, with a one-physical-pixel strip visible to keep Android drawing, then translates into position without constructing another view or changing alpha. Updated the existing render-gate regression for staging/reveal. OPPO logs confirm workflow wfdf6a961db22345ca resolves to 6 images, all complete before frame readiness. User confirmed “done” after the new build was installed; stopped device interaction. Final `flutter analyze`: no issues; full `flutter test`: all 183 pass. Debug APK build succeeds. Screenshot of final installed paywall: tools/verification/paywall-offscreen-ready-oppo-2026-11-23.png. Release timing/slow-network and SDK-upgrade checks remain future work.

## 2026-11-23 — Skip unavailable automatic paywalls quietly

- Fixed the unsolicited “plans are not available” toast on Home: automatic app-open attempts now skip quietly when RevenueCat is unconfigured, offerings are unavailable, image preparation fails, or the native paywall does not become ready. Failure analytics remain.
- Passed the automatic-open flag into the paywall route so native render failure uses the same behavior. Explicit crown/Settings/premium-button opens retain unavailable-plan feedback; purchase errors remain visible. First-onboarding routing and returning-launch paywall cadence are unchanged.
- Added three automatic failure regressions (offering/images/render), a manual render-failure regression, and an explicit toast assertion for manual offering failure. Focused 8 tests pass; flutter analyze has no issues; full flutter test passes all 187 tests. No APK build, reinstall, or device verification for this change.


## 2026-11-23 — Import remaining Emoji Battery ad IDs from workbook

- Source: /Users/jeet/Downloads/Android Ads Placement Sheet [NEW].xlsx, tab Emoji Battery Customize (ADs 1.1). Read only; workbook unchanged. Used placement names and tiers, with explicit aliases for numbered splash/language/onboarding units and nat_sett. Every existing nonblank code ID matched its source row; none replaced.
- Added 22 missing unit IDs to lib/app/data/ad_ids.dart: 21 all-tier IDs (splash and seven counted interstitials, ten native placements including Exit, Notch banner, rewarded and app-open) and full-screen onboarding hi2. All 44 nonblank sheet ID rows now map exactly to code, covering 43 of 45 placements. No source IDs left unmapped. Repeated comparison adds zero IDs.
- Favorites IDs remain blank in source C100:E102; Editor banner is absent from this sheet and is an unused legacy placement. No invented/reused IDs. Blank waterfall entries still skip immediately. isTestMode=false preserved. Sheet B2 AdMob application ID already matches AndroidManifest.xml (concurrent setup); no manifest edits in this import.
- No APK build, installation or live ad requests performed for this change.
- Validation: dart format unchanged; flutter analyze no issues; flutter test all 187 passed.


## 2026-11-23 — Temporary Favorites native unit reuse

- User requested reusing another native unit because the creation limit was reached. nat_favorites_all now temporarily uses nat_search_all (ca-app-pub-1168261283036318/5112238090); same native format and Home-style layout. Added a TODO immediately above the placement to replace it with a dedicated Favorites unit when available. No changes to the source workbook, placement gates or waterfall order. Updated handoff/next steps to record the explicit exception to leaving missing sheet IDs blank. No build/install or live ad request performed.
- Validation: dart format unchanged, flutter analyze clean, all 187 Flutter tests pass. Phone verification pending.


## 2026-11-25 — Onboarding 2/3 bottom-native blank Android view

- User confirmed the white rectangle is the bottom native ad, not the onboarding artwork. NativeAdCard.instantSwap replaces _ad directly with a cached ad during didUpdateWidget. Its unkeyed AdWidget retained the SDK state/PlatformViewLink from the previous ad, even though the old ad was disposed. The installed SDK binds the view on mount and has no ad-change rebinding in didUpdateWidget.
- Added ObjectKey(ad) to the shared NativeAdCard AdWidget. A different ad now mounts its own platform view; rebuilding the same ad keeps its existing view. Retained instant cached transitions, placement IDs, loading/failure layout and current onboarding refresh behavior.
- Added test/native_ad_placement_swap_test.dart with real AdWidget and mocked Android/ad SDK channels (no network or impressions). Before the fix the second page had only the first platform-view creation instead of two. After the fix the three page IDs each get a separate Android view and same-ad pumps do not create extra views.
- No adb device connected; no APK build, installation or device walkthrough performed. Device-specific rendering verification remains pending.
- Final validation: dart format unchanged; flutter analyze 0 issues; full flutter test all 189 pass.


## 2026-11-25 — Add live sheet’s new native hi2 IDs via Chrome

- User requested Chrome. Browser extension/CDP was unavailable; used the native Chrome window to read the existing Emoji Battery Customize tab (gid 1293319024), then File → Download → CSV. Verified the downloaded tab filename in Chrome Downloads before reading its local CSV. No changes to the live sheet. Source: https://docs.google.com/spreadsheets/d/1aoaAGjXGHQxIwn7ZINguo4N1XLPjWpQvziv88y6wb3o/edit?gid=1293319024#gid=1293319024 .
- Added 22 native hi2 IDs: Splash, Language, Language Selected, OB1/2/3, Home, Permission, Unlock, Hide Apps, Editor, Status Bar, Icon, Customize, Settings, Gesture, Pet, Animation, Sticker, Sticker Library, View More and Pet Library. Full-screen OB hi2 was already configured. All 66 filled source unit-ID rows now match code exactly. Every existing nonblank matching ID was checked before changes; unmapped/contradicting populated rows would stop the import.
- Kept blank hi1/remaining hi2 tiers, existing all-tier IDs, isTestMode=false, priority config, and temporary Favorites/Search and Editor/Notch banner shared units/TODOs. No app ID change, APK build/install or live ad requests.
- Validation: final formatted code checked against all 66 populated live source rows; flutter analyze no issues. First test attempt hit disk-full while writing compiler output; stopped that failed runner and removed only generated build/app/intermediates (APK outputs retained), then reran successfully: all 189 tests pass.


## 2026-11-25 — Restore fixed onboarding position on native failure

- User reiterated that failed bottom natives must not shift onboarding down, while purchased users must get the full layout without an ad. The current onboarding NativeAdCard call no longer passed reserveSpaceOnFailure and its layout tests explicitly expected collapse. Restored reserveSpaceOnFailure:true only on onboarding. The shared failure path already keeps a blank native-style-height slot (216 dp), with original padding, so the expanded artwork/text and controls do not move.
- Premium and config-disabled slots are still removed by willShow before constructing the native card. Purchased users therefore reserve no ad space and have no full-screen native page. Kept other screens’ default collapse behavior and the recent ad-instance key fix.
- Updated regression expectations to hold each of OB1/2/3 controls/slot rectangles unchanged after failure at 360×640 and 360×800. Added purchased layout checks for both sizes with full-screen native enabled in config; asserts no native, no full-screen native, no ad load and controls near the bottom. Existing disabled-slot/full-screen-independence and other-screen-collapse regressions remain. Focused suite: all seven pass.
- No APK build/install or phone verification performed.
- Validation: flutter analyze 0 issues; focused onboarding layout suite all 7 pass. Full flutter test stopped progressing after 177 passes with no failing assertion reported. Interrupted its stalled runner/compiler; a separate Apply-flow run passed 3 tests then exited 255 without an assertion. Disk subsequently reached zero free space, preventing even a shell temporary file. Removed only generated build/test_cache and this run’s stopped compiler directory to save notes; APK outputs retained. Full-suite completion is not verified in this run. No unrelated Apply/Island files changed.


## 2026-11-26 — Import remaining live hi2 IDs and dedicated Favorites unit

- Requested live source: Emoji Battery Customize tab, gid 1293319024, in https://docs.google.com/spreadsheets/d/1aoaAGjXGHQxIwn7ZINguo4N1XLPjWpQvziv88y6wb3o/edit . Attempted Chrome export first; native Chrome controls repeatedly lost the active window/menu. A menu key briefly entered uncommitted text in previously empty I4; restored it to empty and confirmed I4 remains blank through the Sheets connector. No persistent sheet edits. Used connector metadata (exact title and gid), then bounded A1:F150 values to complete the read-only source comparison.
- Added 21 missing hi2 IDs: ten bottom native placements (Island, Island sheets, Backgrounds, Troll, Notch, How-to, Adjust, Search, Exit and Favorites), all eight interstitial placements, Notch banner, rewarded and app-open. Also replaced Favorites’ temporary Search all-tier ID with dedicated nat_favorites_all; removed its now-resolved TODO.
- Verified all 88 populated source ID rows match final formatted code. Existing IDs unchanged except the explicitly temporary Favorites all-tier substitution. Remaining hi1 tiers blank and skipped. Legacy Editor banner retains its existing shared Notch all-tier ID/TODO because this source still has no Editor banner placement. isTestMode=false, priorities, Remote Config and app ID unchanged.
- No APK build/install or live ad requests performed.
- Validation: final code/source comparison all 88 supplied rows matches; dart format complete; flutter analyze no issues. Full test runner stalled after 99 passes without an assertion failure; another same-project runner was also present. Stopped only this run’s stalled runner/compiler, then flutter test test/ad_waterfall_test.dart passed all 11 tests (ID slots/priority/blank tiers/failure fallback/cancellation/timeouts). Full-suite completion remains unverified. Disk nearly full during full validation; cleared only generated Android merged_native_libs and incremental intermediates with no Android build active, preserving APK outputs.


## 2026-11-27 — Separate Sticker collapsible native

User requested matching the reference Sticker loading animation, then explicitly requested a separate native layout without changing other ad layouts. Wireless TECNO connected at 30.0.255.231:39147. The reference runtime hierarchy showed NativeAdView, MediaView and expanded/collapsed containers: this is a collapsible native, not a banner. Captured reference loading and expanded states under docs/reference/target_app/19_sticker_banner_shimmer.png (legacy filename) and 20_sticker_collapsible_native.png.

Added NativeStyle.collapsible / adCollapsible and native_ad_collapsible.xml for nat_sticker only. Reuses existing unit IDs, flags and waterfall. Loading is an 88 dp neutral-gray shimmer (60 dp square icon, two text bars, 98×48 dp CTA pill); loaded ad expands to 288 dp with media. Down-arrow collapses the same native asset views to an 88 dp row via battery_overlay; video pauses and no replacement ad is requested. The collapse control is outside media/CTA assets. Weak native-view registry avoids retaining disposed views; bridge failure leaves the expanded ad usable. Existing native XMLs, small/Home/onboarding shimmers, non-collapsible AdWidget mounting and BannerAdCard behavior remain unchanged.

Validation: flutter analyze — zero issues. All 28 focused tests pass (sticker_collapsible_native_test, native_ad_placement_swap_test, onboarding_native_layout_test, native_banner_waterfall_test, ad_waterfall_test). New SDK bridge tests cover compact loading → expanded → same-ad collapse and safe bridge failure, asserting one request and one platform view. Flutter shimmer preview inspected at tools/verification/sticker-ad-shimmer-2026-11-27.png. Full test suite not run. Arm64 debug APK built successfully (including new Kotlin/XML). No install or verification of our new layout on the phone yet.

2026-11-27 installation follow-up: the existing Play-signed app rejected the debug update (signature mismatch). User removed the old installation; the arm64 debug APK then installed successfully. MainActivity launched and was confirmed resumed on wireless TECNO. No data was cleared by the agent. Sticker ad appearance/collapse was not walked through.

2026-11-27 test-mode installation: at user request set AdIds.isTestMode=true (Google test IDs). Analyze zero issues; all 18 focused ad_waterfall/native_banner_waterfall tests passed. Arm64 debug APK built, installed successfully via adb install -r on TECNO, and MainActivity launched. Saved data retained. No ad walkthrough performed; live IDs/config retained for a future false-mode build.


## 2026-11-27 — Sticker actions stay visible

Inspected current TECNO screenshot: compact native at bottom, Cancel/Save visible only after scrolling past the large preview stage. Moved the action row out of SingleChildScrollView and pinned it above the existing native footer. Content still scrolls; ad layouts/loading/collapse behavior unchanged. Added two view regressions at 360×640/800 asserting both buttons are hit-testable on entry and stay fixed when content scrolls. Analyze zero issues; these and two native-collapse bridge tests all pass (four total). Arm64 debug APK built, installed with data retained and launched; isTestMode=true retained. Updated Sticker screen not walked through on device.


## 2026-11-27 — Corrected Sticker entry scroll (supersedes pinned actions)

User clarified Cancel/Save must stay inside the scroll, with content initially scrolled up enough to expose both above the compact loading ad. Restored the action row to SingleChildScrollView. StickerController owns/disposes a ScrollController and jumps to maxScrollExtent once in onReady; later native expansion and user scrolling do not force the position. Updated short/tall layout tests assert actions visible on entry and moving with scroll. Analyze zero issues; all four action-layout/native-collapse tests pass. Arm64 debug APK built, installed successfully on TECNO and launched; isTestMode=true retained. Updated entry layout not walked through on device.

2026-11-27 minor Sticker entry adjustment: user asked content slightly farther up. Increased scroll bottom padding from 16.h to 28.h, moving the initial bottom-aligned content another 12.h upward; buttons remain in scroll. Analyze zero issues, both layout tests pass, arm64 debug APK built/installed and launched on TECNO. Test mode retained. No device layout walkthrough.


## 2026-11-27 — Battery View More category refresh and V1.4 native placement

CategoryView passes categoryId to an opt-in NativeAdCard refreshOnSelection worker. Initial native still loads normally. Every initialFlowAds.nat_viewmore_count actual changes (bundled default 2) triggers one replacement; same category taps do not emit changes. Changes during a pending load are ignored without a queued request. A due refresh waits until the ad has been mounted/visible at least three seconds; additional switches during that wait coalesce. Hidden/background views cancel the display timer; reappearance starts a conservative new three-second period. No-fill remains retryable on a later count. All other NativeAdCard placements retain their existing behavior.

User also requested the new custom native in Remote Config and the live sheet V1.4, listed simply as Native. Added separate key nat_stk_expand / AdKey.nativeStickerExpanded, moved only the collapsible Sticker layout to it, restored the original nat_sticker style to small. Bundled config: initialFlow=true, preload=false, priority [1,2,3]; cacheNextOnLeave=false avoids a background refill. Three live tiers are blank in ad_ids.dart with a TODO; test mode remains true and uses Google's native test ID. Existing nat_sticker and nat_custom IDs retained. Updated docs/REMOTE_CONFIG.md with both controls.

Google Sheets skill used: live Android Ads Placement Sheet [NEW] → Emoji Battery Customize, gid 1293319024. Added Native names nat_stk_expand_hi1, nat_stk_expand_hi2, nat_stk_expand_all under ADs (1.4), A2:F4. ID column E remains blank pending actual AdMob unit creation (no IDs invented). Copied existing row formatting and Native validation; LEN formulas report 18; description wraps; only the three new rows auto-sized. Values/formulas/validation/style metadata read back and verified, original 1.1 section retained. Native visual rendering unavailable; verified through API metadata only.

Validation: analyze zero issues; 22 focused tests passed (category_native_refresh, native_ad_placement_swap, sticker_collapsible_native, ad_waterfall, remote_config_service). New SDK-bridge tests cover count 2/3, initial load switching, exact 3-second shown minimum, queued-switch coalescing, no overlapping replacement requests and later no-fill retries. Arm64 debug APK built successfully. Full suite not run, APK not installed and Firebase config not published for these changes.


## 2026-11-27 — Same category native refresh in Sticker Details

StickerLibraryView now passes controller.tab to NativeAdCard.refreshOnSelection, reusing the battery View More guards without changing the native layout or IDs. Bundled initialFlowAds.nat_stk_lib_count=2 controls its category-change threshold independently. Category changes during loading are ignored; a pending due refresh waits for at least three seconds shown and coalesces further changes. Expanded the SDK bridge regression to both placements and counts 2/3, including no-fill retries. Analyze zero issues; all 10 focused refresh/config tests pass. Remote Config guide updated. This follow-up has not been rebuilt, installed or checked on device, and Firebase has not been published.


## 2026-11-27 — Same category native refresh in Status Bar Customize

EditorController emits nativeAdSelection only on actual Battery/Emoji category changes; EditorView passes the shared signal into NativeAdCard.refreshOnSelection. Both Customize→Status Bar (nat_statusbar) and battery item editor (nat_editor) use the existing guards. Bundled initialFlowAds.nat_statusbar_count and nat_editor_count each default to 2. Repeated category taps, item selections and section expansion do not count. Initial native load, existing Home native layout, IDs and forced refresh after icon-editor return are retained. Remote Config guide updated. SDK bridge tests now cover both editor placements with counts 2/3, pending loads, display minimum, coalescing and no-fill; editor route regressions verify both category signals/repeated taps and save/back icon return. Analyze zero issues; all 16 focused refresh/editor/config tests pass. No APK rebuild/install/device verification or Firebase publish for this follow-up.


## 2026-11-27 — Swap Home Trending and native

At user request moved Trending immediately before nat_home, after the feature carousel; Christmas and remaining category rows retain order below the native. Kept the existing section/ad dimensions, horizontal padding and 18.h bottom margins. Shared section builder avoids duplicating the Trending rendering. Ad layout/IDs/refresh behavior unchanged. Analyze zero issues; all eight existing Home/paywall-entry widget regressions pass. No new tests for this reversible ordering change; no APK rebuild/install or device verification.


## 2026-11-27 — Main tab native retries after first failure

Root cause: NativeAdCard._tabChanged returned unless _seenOnTab was true; this flag was set only for successfully loaded ads. A failed native collapsed to zero height, so it could not become visible again to trigger a retry. Tab return now explicitly retries _failed slots as well, restoring shimmer and clearing failed state, while _loading short-circuits duplicate requests during an in-progress initial load/retry. Leaving still requests nothing. Added six regressions for Home, Customize and Settings with failure before leaving/while away, repeated failure retry and rapid switching during pending loads. Analyze zero issues; all 15 focused tab-retry/category-refresh/OB-view regression tests pass. No APK rebuild/install/device verification for this fix.


## 2026-11-27 — Home repeated native rows and scroll-triggered cache

Added optional Home media natives after every six category rows following the original Trending/ad block, using existing nat_home IDs/layout/margins. initialFlowAds.nat_home_repeat=true enables repeats; false retains exactly one ad. nat_home_row_count=6 controls the interval. Values are exposed through RemoteConfigService; interval is validated as positive and the repeat flag as boolean on remote activation. Home observes revision to update slot count live. Extra NativeAdCards do not refill on leave or force an off-screen tab reload.

User then requested a single preload when starting to scroll, retained in cache until used. Home listens only to user vertical ScrollStartNotification at depth zero, only while repeats are enabled and a repeat slot exists. Calls the existing matching-layout shared cache warmer; cached/in-flight ads suppress another request. Added tracking for direct visible native loads so scrolling while one is loading cannot launch a parallel background preload. A visible slot consumes the cached ad or awaits the same in-flight preload. Unseen cached ads remain available under the existing 50-minute TTL/config invalidation. Horizontal carousels, programmatic scrolls and repeat-disabled Home do not warm the extra cache.

Validation: analyze zero issues; all 42 focused tests pass (Home repeat/widget live-toggle/scroll triggers, native/banner waterfall and shared-cache pending/retention/consumption/display-loading guards, config service/live delivery, Home paywall entries and tab failure retries). Early widget tests exposed expected simultaneous visible slots with interval 2 and test VisibilityDetector teardown timers; assertions now allow genuinely visible slots and dispose/drain timers correctly. No APK rebuild/install or Firebase publication.

User asked for a fast-scroll impression solution. Suggested keeping an unattached ad cached until a slot is ≥50% visible and scrolling pauses briefly, retaining an already attached ad at its slot, and verifying actual SDK onAdImpression callbacks; cannot guarantee an impression. This visibility/pause guard is a proposal only, not implemented. Official Google docs confirm NativeAdView automatically records impressions and provides onAdImpression: https://developers.google.com/admob/android/native/advanced .


## 2026-11-30 — Strict Remote Config tier selection

At user request, changed orderAdUnitIds to use only the exact positions in googleAdsPriority, preserving order and existing blank/invalid/duplicate-ID filtering. Removed the final append-all-configured-IDs step. [3] attempts all only and ends on either success/failure; [3,2] tries all then hi2 if needed; [1,2,3] retains the full hi1→hi2→all waterfall. A blank selected tier does not cause an omitted tier to be requested. Missing/empty priority configuration retains its existing [1,2,3] default. Config JSON values, stored IDs, test mode, layouts and native cache structure were not changed. Remote Config documentation and accessor comment updated.

Validation: flutter analyze zero issues; all 60 focused tests passed (ad_waterfall, native_banner_waterfall, remote_config_service, remote_config_live, ad_config_update). Added exact-selection/blank-tier helper cases, exact-list config regressions, and mocked native/banner SDK requests for [3]/[3,2]/[1,2,3] with first/last success and exhausted failure; config cancellation/cache invalidation regressions pass. Existing reward preload fixture was stale (expected true while bundled rew_free=false); aligned that expectation to the existing config without changing production flags. No full suite, build/install, device serving test or Firebase publication for this change.


## 2026-11-30 — Splash → Language native preload timing and first-frame cache

Two causes found: SplashController requested nat_lang only after awaiting splash interstitial dismissal, leaving no preload time before navigation; NativeAdCard also waited for visibility even when a ready native was cached. Splash now starts next-screen native preload immediately after AdService.init completes, while Splash/interstitial is active. A memoized future keeps one preload attempt per Splash run; the post-interstitial handoff reuses it as a fallback. The same startup helper chooses nat_lang / nat_ob1 / nat_home according to saved first-run state. Purchase startup gating/premium skips remain intact.

NativeAdCard.instantSwap now consumes a ready cache during initState as well as placement changes. LanguageView opts in, so both initial nat_lang and the preloaded nat_lang_sel replacement skip the artificial shimmer/visibility delay. A genuinely unfinished request still uses the normal shimmer/wait path. Other ad layouts are unchanged.

Validation: flutter analyze zero issues; all 35 focused tests pass (splash_purchase_check, native_ad_placement_swap, language_settings_return, native_banner_waterfall). Startup regression delays SDK readiness/interstitial dismissal and asserts Language preloads before interstitial dismissal exactly once. SDK-view tests assert Language and onboarding cached natives render without shimmer on their first widget frame, before visibility callbacks, and swaps mount fresh platform views. Premium startup and Settings language return regressions pass. Test harness corrected to use explicit binding registration and 360×800 geometry.

Built signed arm64 release APK at build/app/outputs/flutter-apk/app-release.apk (59.8 MB). Installed phone APK was inspected while connected at 30.0.255.231:45017; release signing cert matches (SHA256 23057497…04a08efa), so updating can preserve data. Existing source isTestMode=false (live IDs) was preserved; no signing/config-mode changes. Phone disconnected during the build; adb install could not start, reconnection refused and mDNS found no endpoint. Asked user for current Wireless debugging port; installation pending. No app-data reset or first-run device walkthrough performed.

2026-11-30 installation follow-up: user supplied port 38503. Connected to 30.0.255.231:38503; adb install -r of the signed arm64 app-release.apk succeeded, then MainActivity launched and was confirmed as mResumedActivity. Existing data retained. Current release includes strict tier-selection and Splash/Language cache timing fixes. First-run Language flow was not reset/walked through.


## 2026-11-30 — Reserve Language/onboarding native preloads for their own pages

User reported the same loading behavior on OB2 and requested line-by-line fixes before any further app run. Confirmed nat_ob2 preload is requested from Language.onInit and checked again from Onboarding.onInit, with bundled preload enabled. Found a separate cache race: takeNative preferred own entries but otherwise took any same-layout cached entry. If OB2 completed before OB1, OB1 could consume OB2's ready ad while its own preload was pending, leaving OB2 without a ready cache. Language/nat_lang_sel had the same race through their shared large layout.

Added a first-run page set (nat_lang, nat_lang_sel, nat_ob1/2/3): takeNative requires own cached entry and loadNative waits only for its own in-flight load. Other placements keep existing shared-layout cache behavior. Updated cache comments. Added reverse-completion SDK regressions for Language→selection, OB1→OB2 and OB2→OB3, asserting the later preload survives and no extra SDK request is made. Analyze zero issues; all 38 focused native/cache-view/splash/Language tests pass. No APK build, install, app launch or device state changes; wait for user to say run.


## 2026-11-30 — Collapse inline native-ad spacing after no-fill

User reported blank gaps among Notch styles after native failure and requested the same check in Wallpaper Details (BackgroundsView list). NativeAdCard already collapses on failure; the blank space came from GridWithAd's unconditional 12.h gaps before/after its ad, and ListView.separated's two separators around an empty ad item.

GridWithAd now leaves only its normal 10.h grid row gap. Its Notch/Troll NativeAdCard callers own optional top 12.h + bottom 2.h margins; together with the row gap these preserve original 12.h spacing above/below a loading/shown native, while failing/disabled native margins collapse entirely. BackgroundsView uses ListView.builder with normal 12.h spacing on wallpaper rows, and the native owns its 12.h top margin. After no-fill/config-disable, only one normal wallpaper gap remains. Selection/navigation and ad layouts/IDs are unchanged.

Analyze zero issues; all 10 focused spacing/scroll-hint tests pass. New geometry regressions cover loading spacing and failed/disabled collapse on Notch, Troll (shared grid) and the actual wallpaper list. Test animation pumps drain newly laid-out wallpaper row animations after collapse. No build/install/app launch; user asked to fix source first and wait for a run command. OB3 was also checked: preload starts on OB2, its flag is enabled and the earlier first-run cache reservation fix already covers OB2→OB3.


## 2026-11-30 — Authorized release run: page-native cache + inline spacing

User explicitly requested “ok run in release”. Built signed arm64 app-release.apk (59.8 MB, 181.2 s), preserving the current isTestMode=false/live-ID configuration. Previous wireless port 38503 refused; user supplied 33817. Connected to 30.0.255.231:33817 and adb install -r succeeded, retaining saved data. Started MainActivity; pid 13200 and mResumedActivity confirmed. Release includes the first-run Language/onboarding own-preload reservation and Notch/Troll/wallpaper failed-ad spacing fixes (previous focused checks: analyze clean; 38 cache/first-run tests and 10 spacing/hint tests passed). No full suite or first-run/no-fill walkthrough; no app-data reset. User was reminded about the Accessibility off→wait 5 s→on rebind if needed after reinstall.


## 2026-11-30 — Release log inspection on OPPO: preload works, no-fill retries cause loaders

User requested another-device release/log inspection. Wireless 30.0.255.181:44247 rejected this host with SSLV3_ALERT_CERTIFICATE_UNKNOWN; pairing details were incomplete. User redirected to old device (saved port refused), then USB OPPO CPH2127 appeared as 468efcd0. Installed current signed release successfully without removing data. Began bounded live logcat capture before launch (no buffer clearing), launched MainActivity and captured Language screenshot. User ran the onboarding sequence and asked to check logs; no further UI navigation after that message. Two automated taps based on the preceding Language screenshot landed after the user had advanced the UI and opened Favorites; ad creatives were not tapped. No data reset or saved preference edits.

Focused log: tools/verification/onboarding-native-oppo-2026-11-30.log (filtered Ads startup/first-run records; full temporary capture /tmp/battery-oppo-release-ad-flow-2026-11-30.log). Native requests used the all-tier live IDs; no extra omitted tiers. SDK ready 11:10:15.137; nat_lang preload request 15.138, cached 19.566 BEFORE splash interstitial showed at 19.663. Language opened 23.283 and simultaneously preloaded nat_lang_sel, nat_ob1 and nat_ob2 (SDK requests 23.515). nat_lang_sel cached 25.433, shown 26.156. nat_ob1 cached 25.227 and shown 27.817 after onboarding opened 27.330; no second nat_ob1 SDK request, so its preload/cache handoff worked.

nat_ob2 preload failed No fill at 24.621. Onboarding.onInit retried at 27.344, failed No fill at 28.311. OB2 entered at 29.323 with no cached ad and requested again; failed No fill at 29.810. This third request explains OB2 loading even though its earlier preload was attempted. nat_ob3 similarly failed its page-2 preload 29.972, retried on entry 32.035 and failed 33.138. Full-screen native failed preloading at 28.155 and entry retry at 31.550. These are SDK No fill results, not absent preload calls. Existing retry policy remains unchanged; user has only requested inspection so far. No build or source changes during audit. Stopped log capture after inspection.


## 2026-11-30 — App-wide native cache and failed-ad spacing audit

User accepted the last checked flow and requested checking native cache use and empty spacing throughout the rest of the app. Retained the existing native load policy: ordinary placements reuse compatible layout cache, first-run Language/onboarding use their own planned cache, and visible slots join pending preloads. Added SDK-cache regressions for all seven NativeStyle layouts and a wrong-layout rejection case; existing tests cover pending-load de-duplication, first-run reservation and config invalidation. Did not alter preload switches, IDs, native asset layouts, retry policy or fullscreen ad flows.

Found ad-only gaps outside collapsing NativeAdCards in footers/sheets. Moved those gaps into the cards’ margin property on Language, editor, battery View More/category, Search, Favorites, Sticker main/library, Pet main/library, Animation, Island main, How-to-enable, Gesture, Island sheets, Sticker Adjustment, permission, unlock, hide-apps and exit sheet. Existing loaded/shimmer geometry is preserved; no-fill/config-disable removes the ad and its own spacing. Kept normal content gaps (e.g. Customize cards, Apply button padding and system safe areas). Existing Home/Settings/Icon/Notch/Troll/background spacing already belonged to the appropriate card/normal rows. Splash and onboarding intentionally reserved heights/padding remain unchanged. Fixed NativeAdCard’s unsupported-platform branch to return completely empty when global diagnostic placeholders are hidden, instead of retaining its margins.

Validation: analyze zero issues; all 113 focused tests passed across native-margin collapse (ordinary placements in failed/disabled/unsupported states), seven-layout SDK cache reuse, wrong-layout rejection, config invalidation, tab retries, category refresh, Search/Favorites pinned ads, Island/permission/exit sheets, inline Notch/Troll/wallpaper spacing, onboarding reserved/failure/fullscreen wait, Splash subscription/preload, language first-frame swaps, icon-return editor behavior, pets and Sticker entry scroll. Exit layout assertion now measures actual shimmer content rather than its newly margin-inclusive card bounds. New service test cleanup explicitly force-deletes GetxService to remove listeners between config cases. Full suite not run. No APK build/install/app launch/device navigation after audit; user’s source-first/run-on-command preference retained.


## 2026-11-30 — Exit uses only a cached native, with layout decided before opening

User requested improving Exit’s low show rate by reusing any ready native cache, making no new request on a cache miss, and avoiding sheet height changes after opening. User additionally confirmed not to remove its config. Kept assets/config/remote_config.json and nat_exit stored IDs unchanged; initialFlowAds.nat_exit still gates serving, googleAdsPriority remains present.

Added AdService.takeCachedNativeForExit: synchronously takes an unused compatible cached native before Get.bottomSheet, preferring the existing large layout then other positive fixed-height layouts. First-run Language/onboarding reserved entries and the zero-height fullscreen layout are excluded. Cached entries still undergo existing TTL cleanup. Empty/disabled/unsupported cache returns no ad. preloadNative/refillNative explicitly skip nativeExit; loadNative(nativeExit) is also cache-only and never waits or requests, so even remote preload=true cannot launch an Exit unit request. Normal cache behavior for other placements is retained.

Exit sheet now owns the selected cached NativeAd directly, rendered at its exact unscaled factory height rather than assuming every cached ad is large. Choice is snapshotted before opening; no shimmer, late-cache injection, resume reload, layout swap or leave refill. If serving is disabled while open, ad hides within the fixed slot so sheet height is preserved. Ad disposed only when sheet unmounts. Existing button ordering, highlighted Back to App and native border styling retained. Without cache, sheet has no ad slot/margin from the outset. Existing IDs/priorities remain for compatibility; reused ads retain their original loaded unit/paid callback attribution.

Validation: analyze zero issues; 67 focused tests pass (Exit sheet, native/banner waterfall/cache, config invalidation, native margins). Tests cover empty/late cache, all six fixed-height cached native layouts, exact factory heights, unchanged bounds over time/config disable, no requests/preloads, disposal, duplicate back, Exit/Back/dismiss, short 320×640 screens with large text in English/Arabic, and the existing four-locale no-ad actions. SDK service tests cover Home media cache reuse for Exit, retained cache on Exit flag=false, protected first-run/fullscreen entries, and zero requests even with Exit preload enabled. No full suite, build/install, app launch or device changes; waiting for user’s run command.

## 2026-12-01 — Shared cache-first interstitial flow

User requested the existing native cache-first rule for interstitials too. Previously counted screen triggers always called their own SDK waterfall while an unused Splash interstitial could remain cached. The central counted flow now waits for an existing Splash preload, takes a fresh cached interstitial first, and only requests destination units if none is available. One-owner consumption prevents reuse; the existing full-screen guard blocks concurrent triggers. Destination permission is rechecked after the wait; disabled/count-skipped triggers preserve cached ads. Existing source onPaidEvent callback stays attached, so revenue remains attributed to the original loaded unit. No new preload/refill or config/ID changes.

Added a 50-minute interstitial cache TTL and retained config cancellation/disposal. Splash consumes through the same cache helper. Pending preload waiting uses the existing configured Splash load budget; if it fails, the destination still gets its normal 8-second load budget. Late request success after timeout is still disposed by requestAd (unchanged).

SDK-bridge regression coverage: cached Splash reuse after count skip, single consumption then destination request, pending preload reuse, rapid-trigger suppression, failed preload fallback, disabled destination before/during waiting, and config invalidation. Corrected the older rewarded fixture’s expected request count to match the existing bundled rew_free preload=false (production config unchanged). flutter analyze: no issues. 33 focused tests passed (full_screen_waterfall, ad_waterfall, ad_config_update, splash_purchase_check, full_screen_ad_presentation). Source only; no build, install or device test requested/performed.

## 2026-12-01 — Six additional WebP wallpaper variants

User requested more wallpaper variants and WebP conversion to reduce size. Generated six individual pastel illustrations with the built-in image_gen tool: peach hearts, mint meadow/daisies, dreamy lavender galaxy, ocean pearls, peach sunset, and candy confetti/ribbons. Kept the central area calm for status icons. Converted using the existing full-bleed center-fit convention to 1080×140 strips, then cwebp -q 90 -alpha_q 100. New bundled assets are assets/images/backgrounds/bg_13.webp through bg_18.webp; all existing assets/IDs retained. MockCatalog.backgrounds grows from 12 to 18, with corresponding fallback emoji. Existing pubspec folder registration already includes them.

Six final WebPs total 33,626 bytes (3,606–7,942 bytes each), versus 765,753 bytes for equivalent PNG strips: 95.6% smaller. Original generated PNGs and strip PNGs retained outside bundled assets under tools/sheets/done/bg_13..18_*_2026_12_01.png; exact prompts and source/asset mapping in tools/wallpaper_variants_2026_12_01.json. Contact-sheet preview: tools/verification/wallpaper-variants-2026-12-01.jpg. Visually inspected final WebP strips and checked all dimensions/formats. flutter analyze clean; all 290 tests pass; git diff --check clean. All 18 wallpaper assets decode successfully as 1080×140 WebP with complete sequential IDs. No build, install, launch, phone interaction or data changes.

## 2026-12-01 — Backgrounds repeated natives and forward-only cache warm-up

User requested natives after every three templates (previously one ad at position two), remote interval control, downward-only scroll preload, and confirmation that an unseen preload can be used by Status Bar Customize on return. Added initialFlowAds.nat_bg_count=3 and a safe-default getter; ListView maps templates plus repeated ad slots, rebuilds from config revision. Existing nat_bg IDs/flags, Home media factory/190 dp dimensions, immediate background selection and ad-owned failure margins retained.

One warm-up per forward user vertical drag calls refillNative(nat_bg). Shared service already suppresses requests if a matching ad is cached/loading/being requested by a visible slot. No initial scroll warm-up, upward/horizontal/programmatic warm-up, or disposal refill. Keep-alive ad-slot wrappers plus loadOnce preserve each visited slot during scrolling. Existing shared media pool already supports nat_bg→nat_statusbar/nat_editor; editor openBackgrounds now refreshes its native on both selection and Back so it actually consumes that cache/preload instead of retaining its previous ad indefinitely. Closing after controller disposal does nothing.

Validation: flutter analyze clean; 66 focused tests pass (backgrounds_repeated_native, editor_ad_return, inline_native_spacing, native_banner_waterfall, remote_config_service). Covers interval/live changes, direction filtering/one warm-up per drag, visited-slot retention, cache and pending-preload handoff without a second SDK request, pick/back editor refresh and failed/disabled spacing. Existing spacing fixture explicitly uses nat_bg_count=1 to isolate adjacent-row geometry, and pumps newly revealed lazy-row entrance timers. No build/install/device interaction.

## 2026-12-01 — Ad-loading visual concept with planned Lottie composition

User requested another animated ad-loading visual with generated art and Lottie. Inspected current ad_loading_dialog.dart, theme, splash_loader.json, and reference images. Generated one Cloud Battery Buddy portrait mock with built-in image_gen using existing pink/lavender visual references and Lottie loader frames. Saved PNG/WebP (47 KB) and exact prompt in docs/codex/ad_loading_variants/. Proposed motion: mascot bob, heart/sparkle pulse, existing Lottie sweep. This is a STATIC concept, with no real animation or app integration yet; awaiting selection. Chrome LottieFiles battery gallery opened, but screenshot capture unavailable and native focus changed; no external animation downloaded. No production code, build/install or device changes. Checks not rerun for docs/image-only work; preceding wallpaper validation: analyze clean, 290 tests passed.

### Ad-loading light revision

User requested a light background with less visual distraction. Edited the concept with built-in image_gen: near-white blush surface, small centered battery mascot, Loading ad label and minimal loader only; removed hat/clouds/hearts/sparkles/subtitle. Saved battery_buddy_light.png/.webp and exact prompt under docs/codex/ad_loading_variants/. Static mock only; proposed Lottie sweep/mascot motion still awaits implementation. No app source/build/device changes.

## 2026-12-01 — Selected Cloud Battery Buddy ad loader implemented

User rejected the very light revision and explicitly selected the first pink/lavender concept. Replaced the old wave/spinner presentation in ad_loading_dialog.dart with a generated background and separate transparent mascot, both WebP (background 8,620 bytes, mascot 61,018 bytes, 640×640). Source PNGs retained in tools/sheets/done/. Existing splash_loader.json supplies the real pink sweep on a 1.8-second controller; mascot floats gently by 6.h over 3.6 seconds. Artwork has no baked UI copy; existing loading label remains translated/customizable, new “A little cuteness while you wait” subtitle added to all 13 dictionaries (AI translations). Existing RawDialogRoute ownership, non-dismissible back behavior, immediate SDK handoff, failure cleanup and route-only removal are unchanged; no artificial delay.

Both controllers pause for reduced motion and TickerMode, and dispose on route removal. Layout uses SafeArea and scroll fallback for short screens/large text. Existing production app/assets/theme used directly; no new app/prototype/server. Image-to-code workflow delegated only the mascot asset. Added tests for live animation → reduced motion pause, short 320×640 with 2× text/custom label/back blocked; existing lifecycle tests cover success/error/overlapping dialog cleanup. Render captured through Flutter widget test at 360×800 logical, 720×1600 pixels with actual font/assets; comparison in tools/verification/ad-loading-comparison.jpg. First QA identified slightly small title and low group; changed heading 30→34sp and removed extra 24.h top spacer, final capture and normalized side-by-side comparison pass (design-qa.md). Full suite: 298 pass. All five focused checks pass again after typography adjustment. Analyze clean. No APK build/install, app launch or device changes.

## 2026-12-01 — Further WebP compression for ad-loading artwork

User requested WebP conversion to decrease size. Both shipped assets were already WebP; recompressed them from the original PNG sources with cwebp -q 80 -m 6 -metadata none (mascot -alpha_q 100), retaining background 720×1600 and mascot 640×640 with transparency. Background: 8,672 → 5,186 bytes; mascot: 61,018 → 47,358 bytes. Combined: 69,690 → 52,544 bytes, 24.6% smaller. Existing .webp paths unchanged; no PNG copies in bundled assets. Original source/concept PNGs remain outside the bundled assets. Visually inspected compressed images, checked formats/dimensions/alpha; no source code or timing changes. flutter analyze: zero issues; full suite: all 299 tests passed. No APK build/install/device changes.

## 2026-12-01 — Category native retries after collapsed no-fill

User reported Battery details native no longer loading on later category changes after a refresh failed. Cause: failure collapses NativeAdCard to zero height; VisibilityDetector sets _visible=false, and both _selectionChanged and _refreshSelectionIfDue rejected it. Earlier regression covered no-fill but never emitted the actual zero-size visibility callback.

NativeAdCard selection refresh now accepts a failed collapsed slot and restores its visible request state when its configured category-change count is due. Normal hidden successful slots remain ignored. Existing count defaults/config keys, one pending request guard, ignoring changes during loading, coalesced due refresh and three-second successful-display timer retained. Fix applies to all selection-refresh placements: nat_viewmore, nat_stk_lib, nat_statusbar and nat_editor; no config/ID/layout changes.

Expanded all eight category tests (four placements × counts 2/3) with explicit zero-size callbacks after consecutive failures, successful recovery, changes during retry loading, and exact 2999ms/3000ms display timing after recovery. flutter analyze clean; 21 focused tests passed (category_native_refresh, editor_ad_return, native_tab_retry, native_ad_margin_collapse). Source only: no build/install/device interaction.

## 2026-12-01 — Approved Sticker category restructure and Details ad verification

User approved the proposed plan: remove Love, add Common with 3 each from Festival/Sports/GTA6 (9 total), no borrowing from first category Chibi, show 9 per category and preserve ad rules. mock_catalog.dart now puts Common second, suppresses Love even during automatic folder discovery, gives Common original source picks 10–12, and caps ordinary categories at the first 9. Nothing copied/deleted from bundled art; source IDs/categoryId/path retained and moved picks no longer show in their source picker. Chibi/Pets picks 10–12 are hidden to keep nine; saved placements remain resolvable.

Separated the raw sticker asset cache from curated picker lists. byId includes complete raw lists and retired Love, so existing saved hidden/moved/retired stickers remain valid. StickerLibraryController normalizes retired/invalid incoming category to Chibi and ignores invalid tab requests. Added Common translations to all 13 dictionaries (AI wording).

No new ad implementation needed: the shared collapsed-failure retry fix already applies to nat_stk_lib. Added an actual StickerLibraryView/controller regression showing nine-item tabs, repeated failed/collapsed native retries every two real category changes, same-tab taps ignored, and no category-driven request while already loading. Existing category tests cover all four placements and counts 2/3 with recovered ads held 2999ms then refreshed at 3000ms.

flutter analyze clean. 26 focused tests pass: sticker_categories (3), sticker_details_ad_retry (1), category_native_refresh (8), sticker_actions_layout (2), sticker_collapsible_native (2), gta6_category (3), localization (7). Catalog tests load the real AssetManifest, verify nine unique picks per category, actual Common source art exists and old IDs still resolve. Source only; no build/install/device interaction.

## 2026-12-01 — Notch Details bottom banner loading shimmer

User reported blank white at bottom of Notch Details instead of shimmer. The bottom slot is BannerAdCard(ban_notch), separate from the inline native. BannerAdCard previously drew a white Container with null child until its banner loaded. Added a compact lilac/white Shimmer skeleton (square icon, two text bars and CTA pill) in the existing strip, including SDK startup. Loaded banner size/content and inline native shimmers/layouts are unchanged. Disabled/premium gates now hide the strip before readiness as well. Used the existing instance isSupported test seam instead of static platform checks in banner build/load/resume; Android behavior unchanged.

Added SDK-bridge tests for startup/loading shimmer, successful replacement by AdWidget, failure collapse and disabled-before-ready zero-height footer with no request. flutter analyze clean; 54 focused tests passed (notch_banner_shimmer, inline_native_spacing, native_banner_waterfall). No build/install/device verification.

## 2026-12-01 — Home repeated native retry on tab return

User reported repeated scroll natives on Home never retrying after failure, while the first native retried correctly on tab return. Cause: NativeAdCard.lazyTabRefresh returned unless _seenOnTab was true (set only when leaving with a loaded ad). Failed slots had _failed=true, no seen marker and zero-height bounds, so neither tab reset nor visibility could wake them.

Lazy refresh now accepts failed slots too, resets _attempted/_failed, restores normal shimmer bounds and requests only if visible (otherwise visibility on scroll starts the load). Existing pending loads are retained and no leave-time request/refill is added. Home repeats always wire refreshOnTab/lazyTabRefresh regardless of reloadOnScrollHome; that setting still controls first-visit scroll warm-up/loadOnce, while Home visits 2+ keep scroll warm-up off. Existing loaded-ad tab return remains unchanged.

Regression tests simulate failure before/while away, collapsed/invisible slots restored on return without offscreen requests, one retry on visibility, repeated failed visits and rapid switches with pending requests. Home integration verifies lazy return remains wired when scroll warming is remotely disabled. flutter analyze clean; all 18 focused tests pass (native_tab_retry, home_repeated_native, category_native_refresh). No build/install/device interaction.


## 2026-12-01 — Image asset size audit and compression

User requested a smaller app, especially Pet On Screen images. Audited all assets: pets + native pose frames were 5,242,024 bytes, batteries 3,803,876, emojis 3,627,204. Pets already use 192×208 WebP, so resolution was retained. Applied lossy WebP q75 to pets/pose frames and q80 to other image assets, encoder method 6 and alpha quality 100. Existing approved ad-loading background/mascot were excluded because already optimized. Only smaller encodings were accepted; all 1,194 candidates were smaller. No catalog, paths, runtime code, pack membership, poses or functionality changed.

Processed images: 16,614,592→13,047,516 bytes, saving 3,567,076 (21.47%). Pets and frames: 5,242,024→4,537,138 bytes, saving 704,886 (13.45%). Batteries: 3,803,876→2,863,812; emojis: 3,627,204→2,806,306. These are source asset sizes, not measured APK/AAB download sizes.

Validated dimensions, decoded alpha bytes for every frame, frame count, duration and loop count against originals before replacement. Visually inspected Christmas/player pet, battery and emoji before/after samples at display size; close appearance with subtle lossy color/detail changes possible. Art remains original dimensions. Reports and comparison: tools/verification/asset-compression-2026-12-01/{report.json,summary.json,comparison.jpg}. Originals backed up outside bundled assets at /tmp/battery-asset-compression/originals (temporary local backup; tracked originals also available through Git). Do not repeatedly recompress optimized outputs; future quality changes should use original source artwork. Existing generators remain unchanged.

Validation: flutter analyze, 0 issues; flutter test, 308 pass. No APK build, installation, data reset or device interaction. Final post-compression pet decoding/flow check: all 9 tests pass (pet_preview_asset_test + pet_flow_test).


## 2026-12-01 — One-time one-hour return notification

User selected the standard Android notification concept and requested +1 hour after closing, with matching-prefix analytics names below 40 characters. Added a separate notification (id 2002, payload/channel `one_hour_reminder`), retaining the existing 19:00 daily reminder. `NotificationService` observes paused/resumed; after onboarding and while notifications are allowed, pause schedules an Android one-shot inexactAllowWhileIdle alarm for departure +1 hour. No running Dart timer, Accessibility grant or exact-alarm permission is needed. The OS handles delivery after ordinary process death; force-stop, disabled channels and OEM background restrictions can prevent it, and Doze can delay it.

`OneHourReminder` serializes schedule/cancel operations and persists its pending timestamp/completion. Returning cancels pending alarms (including overdue but not yet delivered alarms); next departure starts a fresh hour. A consumed alarm or tap completes the campaign for this install. Native failures clear the reservation for retry. This does not infer an impression from the deadline: Android pending-alarm bookkeeping is checked on resume/startup.

Notification title “Your next cute battery awaits 💖”, body “Pick a style and make your status bar smile.”, app-art large icon, expanded text and “Explore styles” action. All four new strings translated into 13 dictionaries (AI wording; native review pending). Android controls system notification layout; the reference image is a concept. ActionBroadcastReceiver added for notification actions. The body/action open Trending's existing battery collection. Cold-start routing waits for Main, skips its automatic paywall for this tap, then opens the collection; warm taps return through Main. Existing daily tap analytics/destination retained. Cold taps log during initialization, warm taps in the callback.

Events (all <40 chars, no custom-dimension registration required): `BT_NOTIF_1H_SCHEDULED`, `BT_NOTIF_1H_CANCELLED`, `BT_NOTIF_1H_FAILED`, `BT_NOTIF_1H_TAP`. Scheduled counts are attempts, not delivered impressions or confirmed non-clicks. Native background delivery does not execute a Dart/Firebase callback; no fake SHOWN/NOT_CLICKED events were added.

Verification: eight coordinator tests cover deadline/duplicate pause, cancellation/rearming, restart after native consumption, overdue pending alarms, permission/onboarding gate, native failure/retry, rapid pause/resume and click/completion persistence/event length. Four widget navigation regressions cover startup wait/auto-paywall bypass, editor/Home warm taps and unchanged daily tap behavior. Explicit Exit awaits native scheduling before SystemNavigator.pop; duplicate lifecycle pause is ignored. Existing notification and localization checks pass. Final flutter analyze: no issues. Full flutter test suite: 319 passed; after the final explicit-Exit/frame-scheduling adjustment, focused reminder/navigation/Exit tests: 31 passed. git diff --check clean. No APK built, installed or device walkthrough performed.

## 2026-12-01 — Import latest dedicated Sticker/uninstall ad IDs from Chrome sheet

User requested Chrome inspection of the linked placement sheet and missing-ID import, then explicitly clarified to use nat_stk IDs from the sheet rather than the differing values in code. Opened the exact Google Sheet in Chrome, selected Emoji Battery Customize and exported a read-only XLSX via the browser export API. Source ADs (1.6) C2:E10 contains dedicated nat_stk_expand/nat_uninstall/int_uninstall three-tier sets. No Sheet cells were edited.

Updated ad_ids.dart: nat_stk_expand now 2518971566 / 4023624920 / 7879109454 (same publisher 1168261283036318), replacing borrowed Sticker Library hi2/all and filling hi1. Sticker Library retains 3897097453 / 5972155515. nat_uninstall = 8850565298 / 7771298245 / 6146838343; int_uninstall = 7907029617 / 7360234705 / 2626782772. Removed fulfilled TODOs and updated source date. Existing isTestMode=true, flags/priorities/preload behavior and unrelated IDs preserved. Legacy bannerEditor shared-unit TODO remains because no dedicated row is supplied.

Independent typed XLSX comparison maps numbered first-run aliases/nat_sett to internal keys: all 97 supplied ID rows match code, zero unknown placements/mismatches; 44 unfilled sheet tiers retained. flutter analyze clean; 71 focused tests pass (ad_waterfall, native_banner_waterfall, full_screen_waterfall, uninstall_flow). No build/install/live SDK serving verification. Source: https://docs.google.com/spreadsheets/d/1aoaAGjXGHQxIwn7ZINguo4N1XLPjWpQvziv88y6wb3o/edit?gid=1293319024#gid=1293319024 .


## 2026-12-01 — Temporary notification device-test release (+3/+6/+9 minutes)

User requested three short-delay notifications after closing, to inspect foreground/background/terminated behavior, plus a signed release APK in Downloads. Added `NotificationTestBatch`, gated by `--dart-define=NOTIFICATION_TEST_369=true` (false by default). It schedules OS notifications with IDs 2303/2306/2309 and independent payloads for +3/+6/+9 minutes relative to the first eligible departure. Duplicate pauses and restarts preserve any pending batch; returns and taps never cancel remaining alarms. Once all three have fired, another departure can start another batch. Notification titles have [TEST 3m], [TEST 6m], [TEST 9m]; existing selected copy, thumbnail, action and collection routing retained.

The variant cancels/suppresses the daily and production one-hour alarms, clears the cancelled production pending timestamp, and preserves the one-hour completion flag. Normal builds remove stale test alarms and keep their existing one-hour/daily behavior. No new permission is added or requested: Android exact scheduling is used if `canScheduleExactNotifications` already permits it (including Android 11); otherwise inexactAllowWhileIdle. Doze/OEM restrictions can delay alarms, and force-stop is not a supported termination test. Test by leaving once, returning before +3m, backgrounding for +6m, then swiping away before +9m.

Analytics names all remain under 40 characters: BT_NOTIF_TEST_3M/6M/9M_SCHEDULED, corresponding _TAP, and BT_NOTIF_TEST_FAILED. Batch errors roll back partially queued alarms so a later departure can retry. Five new coordinator tests cover offsets/unique IDs/payloads, concurrent departures, restart with partial delivery and rearming, permission gate, and rollback/retry. Three new navigation tests cover every temporary notification payload. Full suite with the same test build define: 330 passed. flutter analyze: no issues. APK build/export verification recorded in §5 on completion. No device installation or live notification timing walkthrough requested/performed.


Build/export completed: `flutter build apk --release --target-platform android-arm64 --dart-define=NOTIFICATION_TEST_369=true` succeeded (262.3 s). APK saved to `/Users/jeet/Downloads/Emoji-Battery-Notification-Test-3-6-9min-Release-2026-12-01.apk` (56,723,003 bytes). apksigner verification passed; package com.emoji.battery.and.icon.changer, version 1.5/code 6. Verified compiled TEMP +3/+6/+9 marker in arm64 libapp.so and bundled notification artwork. Original and Downloads copy SHA-256 both `756cf17b944cdd5f2a1747be6d7ef116e588b389c43e2bd6586f78e59952ae86`. isTestMode=true retained. No installation/device interactions performed.

## 2026-12-01 — Prepare ad-loading artwork before first use

User reports the new ad loader's center image/text appear late on the first opening, possibly on a low-end phone. Code inspection found cold image decoding at dialog mount and an asynchronous Lottie.asset builder. The existing regression only inspected after a 500ms pump/manual image precache, so it did not cover a cold first frame. No physical-device profiling was performed; the device-specific cause remains unconfirmed.

Added root AdLoadingWarmup around the existing app builder. After the first app frame it resolves/decodes the background and the exact ResizeImage cache key used by AppImage for the 278.w mascot, plus the existing shared AssetLottie composition. There is no await in startup, dialog entry, ad requests or navigation. Two ImageStream listeners keep just these decoded images live across ordinary cache eviction (about 5.6 MiB decoded on a 720px/DPR2 display); context/size/density changes replace streams, root disposal releases them. Failed preparation logs and retains existing asset/fallback paths. The dialog builds the ready Lottie composition directly instead of introducing its async builder on first use. Text remains native, synchronous and translated; design, image files, route ownership, reduced motion, ad timing and cleanup unchanged. Existing concurrent main.dart notification/shortcut changes preserved.

New delayed-bundle regression holds asset IO during Splash, confirms the app still renders, releases/prepares assets, clears the ordinary cache, then checks exactly the first dialog frame: both RenderImage objects already have decoded images, both text lines exist, Lottie has the ready composition, no duplicate asset reads. Root disposal returns live images to zero. Six focused tests pass including existing handoff/error/overlapping-route/reduced-motion/large-text/back coverage. Full suite: all 331 tests pass. Final flutter analyze: no issues; git diff --check clean. Source only: no APK build, install, app launch, data reset or device timing verification.


## 2026-12-01 — Foreground notification test correction

User installed/opened the temporary APK and waited six minutes in foreground without a notification. The previous test build only armed on paused/explicit Exit, so opening and remaining on Home did not start any alarm. Corrected test-only trigger: Home onReady, notification permission grant, an already-requested permission check and resume all call the same idempotent start. Departure still works; all existing pending deadlines remain intact and no production one-hour timing changes. Renamed the test coordinator operation to start, and added a permission-grant-without-pause regression. No ADB device was connected, so the installed app logs/permission/channel state could not be inspected; this correction addresses the known missing foreground trigger. Corrected release/check results recorded after build completion.


Corrected build checks: analyze clean, full test suite with NOTIFICATION_TEST_369=true: 332 passed. Release build succeeded in 249.8 s. Verified apksigner and compiled startTestReminderIfReady symbol, then copied to `/Users/jeet/Downloads/Emoji-Battery-Notification-Test-Foreground-v2-Release-2026-12-01.apk` (56,723,003 bytes); source/copy SHA-256 `9dabdd3bea4eb2115884f087587e2ecaf61c5b8ebb4f48bbb8606b9ad70adb5f`. User supplied port 33813; connected TECNO KF6j at 30.0.255.231:33813. Read-only package/alarm/log checks found our package absent and no notification logs; the reference package com.tstudio.emojibatteryicon was present and was not opened. Installing corrected release on connected phone; device outcome to follow.


Foreground-v2 installed successfully on TECNO and MainActivity launched. Live log revealed the actual release blocker: `[Notification] init failed ... PlatformException(invalid_icon, The resource @drawable/ic_stat_notify could not be found...)`. AAPT resource inspection confirmed ic_stat_notify was absent from the shrunk release APK. Consequently the notification SDK never reached ready, so neither foreground nor departure could schedule notifications. Added `android/app/src/main/res/raw/keep.xml` with tools:keep for @drawable/ic_stat_notify, and changed AndroidInitializationSettings to the bare `ic_stat_notify` resource name expected by the plugin. Rebuilding a superseding Foreground-v3 APK, with explicit compiled-resource and live initialization/alarm verification required. v2's successful source tests/signature check did not validate dynamically referenced Android resources.


Foreground-v3 release completed (227.8 s): AAPT now contains drawable/ic_stat_notify (0x7f0800eb); apksigner passes. Downloads file `/Users/jeet/Downloads/Emoji-Battery-Notification-Test-Foreground-v3-Release-2026-12-01.apk` is 56,723,535 bytes; SHA-256 `adda71f49cbf2ee1d32890c9b19f637b6a2fb187731d7684fbd6701d29299189`, matches build output. Analyze clean; full suite 332 pass. Installed with adb install -r (data retained), launched MainActivity, current PID 32235. Device logs now show init ok tz=Asia/Kolkata and permission ALLOWED; native dumpsys alarm confirms three window=0 exact alarms for 15:32:51/15:35:51/15:38:51. Read-only screenshot confirmed Home before update; after launch phone reports Awake and MainActivity resumed. Waiting for first delivery; live log saved to tools/verification/notification-foreground-v3-2026-12-01.log. No app data/prefs clearing, no competitor interaction.


Foreground delivery passed: 3m native alarm fired, notification post_frequency count=1, and a user tap callback notification_test_3m arrived at 15:33:01.793. Remaining 6m/9m alarms stayed intact. User then requested background test: sent KEYCODE_HOME at 15:33:44, launcher resumed and app PID 32235 remained background. At 15:35:51 dumpsys notification confirmed active record id 2306 importance=4 while launcher remained resumed. Evidence: tools/verification/notification-background-v3-2026-12-01.log/.png and updated foreground log. No automated notification taps.

User additionally requested the app icon in ic_stat_notify. Replaced the generic vector with a bitmap drawable referencing existing @drawable/ic_launcher_fg; retained the same ic_stat_notify name and shrinker keep rule. Reuses existing app artwork without raster regeneration; Android controls its small-icon monochrome rendering, and the large notification thumbnail remains full colour. Building a superseding AppIcon release separately; no reinstall during the active background test.


Closed-from-Recents test: a fresh V3 batch was scheduled by PID 2844 for 15:43:54/15:46:54/15:49:54. App card was visually identified and swiped out of Recents, then Home shown. No MainActivity remained in activity tasks; the Accessibility-bound service process was retained by Android (am kill did not kill this protected service process). At 15:44:06 Android showed active notification id 2303 importance=4 with launcher resumed, confirming delivery after normal Recents closure, not full process death or Force stop. Evidence tools/verification/notification-recents-close-v3-2026-12-01.log. User confirmed this works.

AppIcon-v4 build completed (175.7 s), signed APK exported to `/Users/jeet/Downloads/Emoji-Battery-Notification-Test-AppIcon-v4-Release-2026-12-01.apk` (56,723,335 bytes, SHA-256 `704e60608881026be285cacfd4636fae024a66ede232fc7454d5a67a137fb22e`). AAPT confirms ic_stat_notify resource 0x7f0800eb resolves to res/ml.xml, compiled bitmap src @0x7f0800e9 (existing launcher foreground). Initial overlapping test/build run failed on missing generated assets/shader; rerunning full suite serially after build passed all 332 tests (64 s). Analyze clean. V4 installed successfully, retaining app data. Before further V4 notification testing, user requested restoring one hour.

Restoring normal release with NO NOTIFICATION_TEST_369 define. Source OneHourReminder.delay remains Duration(hours: 1), default test flag false. Normal init cancels 2303/2306/2309 (posted and pending) and keeps the existing one-time departure +1-hour/cancel-on-return logic plus separate daily reminder. App artwork in ic_stat_notify and release keep rule retained. Build/device alarm verification to follow.


## 2026-12-01 — Recurring inactive-user reminder, random 21–24 hours

User requested another reminder for users who remain installed but do not reopen on later days, retaining the one-hour reminder and using separate event names without 1H. Replaced the fixed 19:00 repeating notification (legacy id 2001 cancelled on init) with a native indefinite chain, not a finite prequeued list or a Flutter timer. RecurringReminder.kt stores localized copy/eligibility and one due timestamp in native SharedPreferences, uses one AlarmManager setAndAllowWhileIdle PendingIntent/id 2401, and arms a fresh uniform random 21–24-hour delay after every delivery. Only latest recurring notification is retained in the tray. MainActivity onResume cancels/resets the inactivity timer; onStop arms once. Boot/package-replaced restore one deadline, with one overdue notification rather than a catch-up burst. Stale broadcasts cannot override a newer countdown. Native delivery does not require Dart, Accessibility, exact-alarm access or additional permissions. Android battery restrictions may delay inexact delivery.

The one-hour id 2002 remains independent/once-per-install and retains its existing cancel-on-return logic and BT_NOTIF_1H events. Native recurring title/body/Explore action match the selected standard notification and saved app locale, with existing app artwork for both small and large icons. Cold/warm recurring taps use explicit REMINDER intent → existing launchAction bridge → recurring_reminder payload → battery collection; they do not complete the one-hour campaign. Temporary NOTIFICATION_TEST_369 remains off in the normal release and suppresses recurring configuration if explicitly enabled for later testing.

New events, all <40 characters and without 1H: BT_NOTIF_REPEAT_SCHEDULED, BT_NOTIF_REPEAT_CANCELLED, BT_NOTIF_REPEAT_POSTED, BT_NOTIF_REPEAT_TAP, BT_NOTIF_REPEAT_FAILED. Native schedules/posts/failures log through the existing Firebase project even when Flutter is closed (release only); tap uses AnalyticsService. POSTED is a system post, not proof of a seen impression. Added direct Firebase Analytics dependency with the same BOM 34.19.0 already used by firebase_core; no SDK version change. Robolectric/JUnit dependencies are test-only.

Tests: six isolated Android/Robolectric tests pass, including 35 successive simulated daily deliveries without launching Flutter, interval bounds and one pending alarm, reboot/update restoration, overdue no-burst behavior, return cancellation, disable gate and stale rejection. Wall-clock dependency is injectable internally for deterministic tests; production uses System.currentTimeMillis. Standalone test manifest avoids initializing unrelated ad/billing receivers. XML report saved in tools/verification/recurring-reminder-native-tests-2026-12-01.xml. Focused Flutter tests: 19 pass, including localized native config, event-name constraints and recurring tap destination. Removed obsolete fixed-hour pure scheduling helpers/tests. Analyze clean. Full release/suite and device scheduling verification to follow. User provided new ADB port 40505 after 33813 refused connections.


Normal release succeeded (236.7 s) and was saved to `/Users/jeet/Downloads/Emoji-Battery-1Hour-and-Recurring-21-24h-Release-2026-12-01.apk` (56,723,403 bytes). SHA-256 `4796c1948cff48cf6453e723a5e53b24c87c73f0c07c56953aa05e2494c2f67f` matches build output. Verified apksigner, manifest recurring receiver, retained ic_stat_notify, compiled native repeat event names and Flutter recurring payload, and absence of temporary scheduling branch. Final analyze has no issues. Six Android tests and 19 focused Flutter tests passed; full Flutter suite running. Phone port 40505 connected briefly then refused further connections; asked user to keep wireless debugging awake/provide current port. New release not installed yet.


Final full Flutter suite: 333 passed (3m07s), analyze clean; six Android tests passed. User supplied port 42423 after 40505 refused; connected and started installing the signed recurring release without clearing data.


Latest release installed successfully with data retained on TECNO 30.0.255.231:42423 and MainActivity launched (PID 10670). Device SDK init ok at 16:14:15.334. Sent Home to leave the app; native BT_NOTIF_REPEAT_SCHEDULED at 16:14:42.139 shows delay 77,842,696 ms (21h37m22.696s), due Dec 2 13:52:04.835. Read-only dumpsys alarm confirms exactly two own app alarms: existing one-hour SDK receiver due Dec 1 17:14:42 and new recurring receiver due Dec 2 13:52:04.835. No legacy 19:00 or temporary 3/6/9 alarms remain. Saved scoped evidence to tools/verification/recurring-reminder-device-2026-12-01.log. Random target is within 21–24 hours; actual inexact delivery may be later under Android batching/battery restrictions. No live 21-hour wait or recurring-tap click performed; 35 simulated delivery cycles and reboot/cancel paths are covered by six Android tests. App icon and notification events retained; source is normal/non-test scheduling. If the overlay stops after reinstall, user can toggle its Accessibility service off, wait ~5s, then on (§9); no Accessibility settings were changed during this work.


## 2026-12-03 — Fetch Remote Config before AdMob requests

User requested startup ordering rather than changing bundled priorities. Added initialFetchFuture in RemoteConfigService: connect restores cache and starts fetch without delaying Flutter rendering; AdService awaits the bounded first fetch/validation/activation before UMP and MobileAds.initialize, so no SDK-ready native/banner/fullscreen load can start early. The first Firebase fetch bypasses the one-hour minimum interval, restored after that attempt for resume refreshes. Fetch failure/invalid JSON/8-second timeout retains the existing validated cache or bundled defaults; a late response still activates normally. Thus offline fallback can still select the original bundled tiers by design. No bundled JSON, ad unit IDs, test/live mode, console values or waterfall selection changes.

Regression coverage checks pending fetch blocks ad startup ID selection, fetched [3] replaces cached [3,2,1], offline fallback, timeout release and late activation. flutter analyze: no issues; full flutter test: 334 passed. No APK build/install or device verification.


## 2026-12-03 — Language hand and screenshot-only reference check

User requested screenshots only, no REA. Used adb screencap on connected Samsung Galaxy A51; user navigated manually. Initial grid: two columns, title Choose your language, subtitle You can change this later in Settings, small hand over English; native initially absent then visible. English selection opens a separate Choose your region screen, with UK, US, Australia, New Zealand, India, Singapore, South Africa, back arrow, hand on first row, and Next after the scrollable list above a bottom native. Different creative visible on region screen; later capture shows loading skeleton. Screenshots cannot establish request/preload timing or failure codes. Captures: tools/verification/language-reference-2026-12-03/01..04. No app taps, resets, installs or REA analysis performed.

Implemented only requested hint adjustment: 52.r→28.r, fallback glyph 34.sp→20.sp; delay 1→3 seconds, existing first-run-only and first-tap cancellation retained. Region screen not implemented. Existing ad flow remains: Splash preloads first Language native; Language first entry preloads selected-language + OB1/OB2; first pick swaps nat_lang→nat_lang_sel in same slot; ✓ opens OB; OB1 starts full native/OB2 fallback, OB2 warms OB3, OB3 warms Home. Configuration/preload/premium flags apply. Analyze no issues; all 334 Flutter tests pass. No APK build/install or on-device verification of our hint.


## 2026-12-03 — Preload Unlock native on Home initialization

At user request, HomeController.onInit calls AdService.preloadNative(nativeUnlock), whose existing remote preload/placement/premium/platform guards decide whether to request. Added preloadAds.nat_unlock=true to bundled config; remote false disables only early warming. UnlockSheet NativeAdCard now uses instantSwap so a ready cached native mounts immediately; loadNative still waits for a pending request instead of issuing another, with normal fallback after failure. No hardcoded all-tier ID: googleAdsPriority.nat_unlock still determines tiers, [3] selects all only. Existing shared-layout cache behavior retained (other compatible placements may consume this ad). Added SDK-bridge regression for enabled/disabled Home preload, one pending request and cache consumption without a new request; updated bundled-preload expectation. Analyze no issues; full Flutter suite 336 passed. No APK build/install or device verification.


## 2026-12-03 — Final single-screen language adjustment

User deferred the extra region/language screen. Retained smaller 28.r hand, changed its first-run reveal delay from 3 to 2 seconds, kept first-selection hide/cancellation, and hid the header confirm button entirely while selected is null. An empty 40.r box keeps the title aligned; selecting a language reveals the existing confirm action. Existing inline language-ad swap and routing stay unchanged. Verified every bundled googleAdsPriority remains [1,2,3]; remote priority selections remain authoritative, with no forced [3] default. Analyze no issues; full Flutter suite 336 passed. No APK build/install/device verification.


## 2026-12-03 — Splash native uses Hide Apps Small layout

User requested matching layouts. Changed AdKey.nativeSplash mapping from compact/adCompact (72 dp) to small/adSmall (88 dp), matching nativeHideApps. Splash reserved height and shimmer follow the existing style mapping automatically. Updated its view comment. Retained unit IDs, remote priority, startup/navigation timing and cache/disposal behavior; this does not yet preserve unused Splash ads. Compact factory remains registered for compatibility. Analyze no issues; full Flutter suite 339 passed (includes concurrent Ninja tests). No APK build/install/device check.


## 2026-12-03 — Shared battery counter, live config defaults, English regions and subscription close

User added Home battery-tap ads and a shared View More counter. Added dedicated int_battery with three empty ID slots and int_battery_count=2, firstThenEveryNth: shared taps 1,3,5…. First View More tap suppresses its ad once per AdService session but advances the same counter (per "increase on any tap"), including editor pick mode. Home feature-card int_home, Search/Favorites behavior, premium/unlock gating and cache-first interstitial behavior remain. Old int_viewmore config/IDs retained for compatibility.

Replaced bundled defaults with the supplied current live values: all existing priorities [3], int_spl_wait=11, nat_bg_count=5, other flags/event values retained; kept new nat_unlock preload=true. Added serving=true/priority=[3] for int_battery, nat_lang_en, nat_lang_en_sel, int_sub_close; new region natives preload=true, new interstitials preload=false. Unit IDs for all four new keys stay blank until the owner supplies final ADs 1.7 sheet. No Firebase/dashboard changes made.

User resumed English region implementation after earlier deferral. Added /language-region in the existing language module with seven options (GB/US/AU/NZ/IN/SG/ZA), small hint at +2 s, selectable rows and scrollable Next above a bottom Large native. Normal first-run language entry preloads nat_lang_en and nat_lang_en_sel; each has an own-preload reservation. English tap opens region page without swapping the covered normal-screen ad. Region selection swaps to the second region native. Next returns the region, waits for the pop frame, saves english_region + language=en, then opens onboarding. Back cancels the draft; other languages and Settings retain existing behavior. Added Choose your region copy to all 13 dictionaries (AI wording); English region labels intentionally remain English. Existing 28.r hand and hidden-until-selected header action retained.

Added int_sub_close for every unpaid rendered paywall dismissal (X/back/dashboard dismiss) without any counter or dedicated preload. Native paywall hides first; existing interstitial cache-first/load-on-demand flow runs before route pop. Purchases/restores and render failures skip; duplicate callbacks guarded; no-fill never prevents closing.

Verification: shared counter at configured 2/3 with interleaved sources, first-View-More suppression at an otherwise-due tap; no-count subscription-close attempts, disable/no-preload, duplicate dismissal, successful purchase and unavailable paywall; real English region navigation/persistence/cancel/hint/native swap and own-cache ordering. Flutter analyze no issues; full Flutter suite 350 passed. No APK build/install or device verification for these changes. Prior screenshots are reference-only and user-navigated.


## 2026-12-03 — Rewarded/battery preload audit and missing=false

User asked to remove rewarded preloads if any, keep the legacy rew_free flag, remove the int_battery preload var, and make missing preload keys false. Call-site audit found _loadRewarded only invoked from showRewarded; neither startup/config/Home nor any preload switch invokes it. int_battery also has no preload call; its existing preloadAds=false entry was unused and is removed. rew_free=false remains for old versions. Updated the misleading AdService class comment.

RemoteConfigService previously merged preloadAds with bundled defaults, unintentionally enabling omitted remote flags. Valid remote preloadAds now replaces that section completely (missing section/key=false); serving flags/priorities retain prior merge behavior. First-install/offline bundled explicit preload=true values remain when no remote config exists. Regression checks partial remote preload sections, omitted formerly-true bundled keys, an absent section, and false rewarded/battery keys. Analyze no issues; full Flutter suite 351 passed. No APK build/install or Firebase publish.

Follow-up: user requested the same cleanup for int_sub_close. Removed its unused preloadAds=false entry too; it is requested only from the unpaid paywall-close flow. Serving/priority flags and IDs remain.


## 2026-12-03 — Persistent ad working handoff

Created docs/ADS_HANDOFF.md and linked it from AGENTS §0/Status/Next steps. Records short placement base keys (<15 chars for new keys; existing 15-char nat_lang_en_sel compatibility exception), sheet suffixes _hi_1/_hi_2/_all versus actual Google unit IDs, live-default payload, explicit opt-in preloads, full startup/language/region/onboarding/Home flow, shared battery counter, subscription close, native layouts/cache and pending unused-Splash preservation. No new behavior changed by this documentation step.


## 2026-12-03 — Galaxy test release and language confirmation correction

Enabled AdIds.isTestMode=true at user request. Initial signed arm64 release built successfully (57.1 MB reported, SHA256 580effa3c925df7b811b1ef7452dd69797751da563e77173debc424afd4c1d51), installed on Galaxy A51 RZ8N50B5YBE and launched (PID 777, version 1.6/7). SDK startup and Google test native/interstitial IDs confirmed; Splash and Language test impressions observed. Evidence: tools/verification/galaxy-test-release-2026-12-03. TECNO was also connected but not targeted. Analyze clean; 351 tests passed.

User then requested moving the first language hand left/down and requiring corner ✓ instead of navigation on row selection. Moved hint right 36→52.w, top 14→24.h (size 28.r and +2 s delay retained). English row now selects only and swaps nat_lang_sel like other languages; corner ✓ opens region. Region Next still saves choice/English and opens onboarding. Updated navigation regression to tap the real corner check and assert selection alone stays on language. Updated release validation/install pending.

Follow-up: applied the same confirmation interaction to the second language/region page: region row selection stays on page, corner ✓ is hidden until selected, and ✓ confirms (bottom Next removed). Region hint moved to right 52.w/top 24.h as on the first language screen. A concurrent edit changed bundled nat_bg_count to 4; preserved it and made the bundled-default test compare against the actual bundled payload, while explicit interval tests still verify configurable values.

Final validation: flutter analyze no issues; all 351 tests passed. Updated signed arm64 release built successfully (151.6 s, 57.1 MB reported), saved to /Users/jeet/Downloads/Emoji-Battery-Test-Release-2026-12-03-Language-Confirm.apk with matching SHA256. Galaxy disconnected during build; only TECNO remained. Requested Galaxy reconnect; did not target TECNO. Updated APK not installed yet. isTestMode=true remains. Both first/region rows select only; their top-right checks are hidden until selection. Both hands moved right52/top24; size28/+2 seconds unchanged.


## 2026-12-03 — Three installed battery-app asset extraction

User requested all battery artwork/assets from the last three opened apps. Both TECNO and Galaxy were connected; recent-task cards were cleared, so selected the three installed battery apps on Galaxy A51 RZ8N50B5YBE, excluding our app: com.tstudio.emojibatteryicon, emojibatteryicon.cuteemojibattery.batteryfun, com.cute.emoji.battery.icon.widget.customize.emojisticker.statusbar. This identifies targets by installed-app inference, not verified last-opened order.

REA pulled all three base APKs and six ABI/density splits. Extracted every assets/ and res/ entry with original bytes and SHA-256: 1,657 / 1,344 / 2,556 files respectively (5,557 total). Pillow opened all 1,237 distinct bundled raster files with no errors; 857 decoded vector drawable XML files indexed. Original PNG/WebP/GIF animation bytes retained. SDK artwork included in full-resource counts. JADX resource decoding generated readable XML; supporting Java output can be partial and is not original source. Searchable local gallery, 17 contact sheets, per-file inventories, APK digests and REA evidence saved under /Users/jeet/Downloads/Battery-App-Assets-2026-12-03; resource ZIP saved beside it.

Online-only coverage is incomplete: TStudio categories endpoint returned HTTP401 Missing signature headers and two embedded CDN defaults returned404. Battery Fun assets endpoint returned401 request_signature_missing_header. Customize app public Volio categories returned plain-text404 inside HTTP200; embedded animation CDN URLs failed TLS validation / access denied. Zero remote artwork downloaded; no credential/signature fabrication, private cache access, paid unlocks or app tapping/launching. All bundled files verified against extracted manifests. No artwork integrated, app code changed or APK installed.

Final validation: flutter analyze reported no issues; flutter test passed all 351 tests (1m46s). Asset archive CRC test passed: 111,572,228 bytes, SHA-256 0d61df813cece4ecf8ed1741f022cd2214422fa1b6ba71ea61491a675721189e.
