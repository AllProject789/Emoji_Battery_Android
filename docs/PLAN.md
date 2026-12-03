# Emoji Battery Icon Customize — Flutter clone plan

## 0. UI direction (decided): follow the target app `com.tstudio.emojibatteryicon`, pink theme
Features/flows = same as sections 1–2 below; **visual layout follows the target app** (screens in
[docs/reference/target_app/](reference/target_app/)).

- **Palette**: pastel pink→lavender background (#FDF0F8 → #F3E8FF), primary gradient purple→pink
  (#B13BFF → #FF3D9A), white cards with soft lilac border (#E9D5FF), dark text #1A1A2E, accent pink #F0459A.
- **Splash**: pastel cloud gradient, mascot on pink battery "85%", pink title, thin pink progress bar,
  "This action may contain advertising".
- **Language**: title + ✓ in top-right (no Next button), rounded rows w/ flag, selected row = pink border + filled radio; native ad bottom.
- **Onboarding**: full-bleed pastel illustration, bold title + subtitle, dot indicator, "Next" text button; native ad bottom.
- **First home entry**: Accessibility Permission bottom sheet (explainer bullets, "I have read and agree" checkbox, Agree gradient button, Close outline button, native ad).
- **Home (tab 1)** — sticky header: "Emoji Battery" + Search, Crown (premium), Heart (favourites) round icon buttons;
  sticky "Enable emoji battery to begin [Start]" card (lilac bg, gradient pill button);
  horizontal feature carousel (Sticker, Dynamic Island, Pet On Screen) — illustrated cards with › chip;
  then category sections (🔥 Trending, Halloween, WC 2026, Football, Mid-Autumn, NFL, Songoku, K-Pop…):
  title + "View More ›" pill, horizontal row of square item cards (lilac border, ♡ favourite top-right).
  Tap item → (if locked) Unlock Items sheet.
- **Bottom nav**: Home · Customize · Setting (active = pink icon + label); banner ad below.
- **Customize tab**: bento grid — big pink "Status Bar Customize / Customize Now" card, Notch card, Status Bar Stickers card, native ad, Battery Troll "Fake Your Battery Level / Troll mode" card.
- **Setting tab**: "Get Premium" gradient banner with crown, native ad, rows: Language Setting (English ›), Not-Allowed App, Privacy Policy.
- **Status Bar Custom editor**: live preview strip (sky/cloud bg), **one scrolling card of collapsible sections**
  (Size: height/left/right sliders · Emoji: category tabs + grid + See more · Battery: category tabs + grid ·
  Customize Icon: Airplane, Ringer, Date & Time, Hotspot, Emotion, Wifi, Signal, Data, Animation, Charge),
  sticky gradient **Apply** button, native ad below.
- **Unlock Items sheet**: "Get it Free" (AD badge, gradient) / "Get All Styles 👑" (outline) + native ad.
- **Paywall**: sticker collage hero + mascot on swing, "Get All Features" (pink), 4 perks with icons
  (Unlock all stickers & battery, Get all pets, Early access, Ad-free), "Enable Free Trial" toggle,
  plans: 3-Day Free Trial then ₹550/week (Best value) · Year Access ₹2,250 (₹321.43/week),
  "Auto Renewable, Cancel Anytime", gradient Continue → button, trial disclaimer, ✕ top-left.
- Extra features in target app: **Dynamic Island**, **Pet On Screen**, favourites (♡). Add to scope.

Reference app observed on device: `com.cute.emoji.battery.icon.widget.customize.emojisticker.statusbar` v1.4.7
(TECNO Spark 7, 720×1600). Screenshots: [docs/reference/](reference/).

## 1. Observed first-launch flow

```
Splash (loading bar + "This action may contain ADS")  → App-open / interstitial ad
  → Language picker (11 langs, radio list, NEXT, native ad bottom)
  → Onboarding 1 "Unique Emoji Battery"     (Next, native ad bottom)
  → Onboarding 2 "Easy Customization"       (Next, no ad)
  → Full-screen native ad page (skip »)
  → Onboarding 3 "Animated Stickers"        (Get Started, native ad bottom)
  → Home (Trending tab)
```
Return launches: Splash → app-open ad → Home (language/onboarding skipped).

## 2. Screen map

**Home shell** — header: Settings ⚙, Feedback ✉, title "Battery Icon", Search 🔍, "ADS ON" toggle (opens paywall).
Banner under header: "Enable emoji battery to begin [Start]" → after enabling becomes "Enable or disable the emoji battery [switch]".
Bottom nav: **Trending · Customize · Gesture**. Collapsible banner ad above nav (expands on tab change).

| Tab | Content |
|---|---|
| Trending | Cards: Stickers (big) · Animation · Themes; category tabs (Diwali, 🔥HOT, Pokemon, 3D Cartoon, Brainrot, Character, Animal…); 3-col grid of battery styles |
| Customize | Status Bar Stickers card · native ad · Battery Troll card ("fake your battery %") · Status Bar Customize · Notch · Animation |
| Gesture | Master toggle "Gesture — use gestures in the status bar for custom actions" + 3 rows: **Single-tap action**, **Swipe up to down**, **Swipe left to right**. Each opens a *Select Action* dialog (radio list + Apply): Open App, Do nothing, Back, Home, Recent, Notification center, Control center, Power source options, Lock Screen |

**Status Bar custom (main editor)** — live status-bar preview (time, emoji, sticker, hotspot/signal/wifi, %, battery) + tabs:
- Battery: grid of battery skins, View More, Percentage size slider (dp), Percentage colour
- Emoji: grid of emojis, View More, Emoji battery size slider
- Theme: Background colour (picker + swatches), Background template grid
- Settings: Height, Left margin, Right margin sliders, Icon colour
- **Apply** → locked item ⇒ *Unlock Items* sheet: **Get it Free (rewarded ad)** / **Get All Styles (paywall)** + native ad

**Other screens**:
- **Sticker editor** — preview, Add Sticker GIF grid, Tutorial, Adjustment dialog (size, rotate, D-pad position), My Sticker 0/10, Save.
- **Animation** — Lottie preview card, Enable Animation toggle, Animation Size slider (dp), Animation Style grid (3-col Lottie thumbs), Apply.
- **Battery Troll Template** — 3-col grid of fake-battery templates; tap = interstitial → applied instantly → back home with green toast "Your battery icon has set successfully!" (no detail screen).
- **Search Template** — search field, native ad, "Most Searched 🔥" tag chips (SpongeBob, Sanrio, Tom & Jerry, Stitch, Cinamon, Minions, Cute, Anime, Heart, Kuromi, Nature), "Recommend" grid.
- **Settings** — Language, Not-Allowed Apps, Privacy policy, Share app, Check for update (+ version).
- **Not-Allowed Apps** dialog — "Apps that hide Battery-Icon": installed-app list with toggles, Set button.
- Accessibility system page (from Start).

**Paywall** — "GET PREMIUM BATTERY ICON" hero, 3 perks (Unlimited library, No-Ad, Early updates), Monthly ₹420 / Lifetime ₹1,050 (Popular) / Weekly ₹110 CTA, Terms · Privacy, close ✕.

**Ads seen**: app-open (Unity full-screen), interstitial before features, native (language, onboarding, home, unlock sheet), full-screen native in onboarding, collapsible banner, rewarded (unlock).

## 3. Flutter architecture

- Flutter 3.x, Android-first. State: Riverpod. Routing: go_router. Storage: shared_preferences (+ Hive for saved configs).
- Visual style: lavender/pink gradient (#F6A8E0 → #C77DFF), white rounded cards (16–20 radius), Baloo-style rounded font.
- Content catalog: local JSON + assets (Codex-made PNG/Lottie) for v1; remote catalog later.
- **Native layer (Kotlin, via MethodChannel)** — required for the real feature, Flutter can't draw over the system status bar:
  - `AccessibilityService` with `TYPE_ACCESSIBILITY_OVERLAY` window drawing the custom status bar
  - Battery `BroadcastReceiver` (level, charging), time, wifi/signal state
  - Not-Allowed apps (hide overlay per foreground package), gestures on overlay
  - Plan: build overlay view natively (fast, survives app kill), Flutter only sends config JSON.

```
lib/
  main.dart, app.dart, router.dart, theme/
  core/ (prefs, models: BatteryStyle, Emoji, Theme, Sticker, StatusBarConfig)
  features/
    splash/ language/ onboarding/
    home/ (shell + trending, customize, gesture tabs)
    editor/ (status bar custom: battery|emoji|theme|settings)
    stickers/ animation/ themes/ troll/ notch/ search/ settings/
    premium/ (unlock sheet, paywall)       ← UI now, logic in phase 3
  widgets/ (StatusBarPreview, GradientButton, ItemGrid, AdSlot placeholder)
android/app/src/main/kotlin/.../overlay/   ← phase 2
```

## 4. Phases

1. **UI (now)** — all screens above with mock data and `AdSlot` placeholders where ads go; working StatusBarPreview widget driven by editor state; locked badges + unlock sheet + paywall UI (no billing).
2. **Native overlay** — accessibility service, config bridge, live status bar, enable switch, Not-Allowed apps, permission explainer screen (better than the original's direct jump to system settings).
3. **Ads** — AdMob (+ mediation): app-open, interstitial (frequency-capped), native, collapsible banner, rewarded unlock.
4. **IAP** — in_app_purchase: weekly / monthly subs + lifetime; ADS toggle; restore purchases.
5. Remote catalog, localisation (11 langs), analytics, release.

## 5. UI build order (phase 1)

1. Project setup, theme, router, shared widgets (GradientButton, rounded cards, AdSlot, StatusBarPreview)
2. Splash → Language → Onboarding (3 pages) with first-run flag
3. Home shell + Trending tab (cards, category tabs, grid)
4. Status Bar custom editor (4 tabs, live preview, Apply)
5. Unlock sheet + Paywall
6. Customize tab + Sticker editor + Battery Troll + Animation + Themes + Notch
7. Gesture tab, Search, Settings (+ Language, Not-Allowed Apps)

## Open items
- **Themes** and **Notch** screens not captured (ads kept intercepting taps). Build from the editor's Theme tab pattern + notch overlay (`island_top_layout` / `imageViewNotch` in the preview) and adjust later.
- Search results screen not captured (tag tap navigated away).
- App name / package name — TBD.
