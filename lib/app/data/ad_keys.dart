/// One case per ad placement. [key] is the lookup key in `initialFlowAds` / `preloadAds` of
/// `assets/config/remote_config.json` (Meowdoku structure). Keys must stay ≤ 15 characters.
enum AdKey {
  // Splash → language / onboarding / home chain.
  nativeSplash('nat_spl'),
  interstitialSplash('int_spl_flow'),
  nativeLanguage('nat_lang'),
  nativeLanguagePicked('nat_lang_sel'), // replaces nat_lang after a language is chosen
  nativeLanguageEnglish('nat_lang_en'),
  nativeLanguageEnglishPicked('nat_lang_en_sel'),
  nativeOb1('nat_ob1'),
  nativeOb2('nat_ob2'),
  nativeObFull('nat_ob_full'), // full-screen native page between onboarding 2 and 3
  nativeOb3('nat_ob3'),
  nativeHome('nat_home'),

  // Other screens.
  nativePermission('nat_perm'),
  nativeUnlock('nat_unlock'),
  nativeHideApps('nat_hide'),
  nativeEditor('nat_editor'),
  nativeStatusBar('nat_statusbar'), // Status Bar customization opened from Customize: Home-style native.
  nativeIcon('nat_icon'),
  nativeCustomize('nat_custom'),
  nativeSetting('nat_setting'),
  nativeGesture('nat_gesture'),
  nativePet('nat_pet'),
  nativeAnimation('nat_animation'), // Small native pinned above Apply on Animation.
  nativeSticker('nat_sticker'),
  nativeStickerExpanded('nat_stk_expand'), // V1.4 separate collapsible Sticker native.
  nativeStickerLib('nat_stk_lib'), // sticker details (library)
  nativeViewMore('nat_viewmore'), // View More (category grid) — Home-style native at the bottom
  nativePetLib('nat_pet_lib'), // View More pets — Home-style native at the bottom
  nativeIsland('nat_island'),
  nativeIslandSheet('nat_isl_sheet'), // Setting / Island / Position: Home-style native below Done.
  nativeBackgrounds('nat_bg'), // See More backgrounds list, every nat_bg_count templates (default 3).
  nativeTroll('nat_troll'), // Battery Troll grid, after the first 3 templates
  nativeNotch('nat_notch'), // Notch grid, after the first 3 styles
  nativeHowTo('nat_howto'), // How to enable, above "Go to settings"
  bannerEditor('ban_editor'), // Status bar custom screen (editor opened without an item)
  bannerNotch('ban_notch'),
  nativeAdjust('nat_adjust'),
  nativeSearch('nat_search'),
  nativeFavorites('nat_favorites'), // Home-style footer, including the empty state.
  nativeExit('nat_exit'), // Exit bottom sheet; loaded only when shown.
  nativeUninstall(
    'nat_uninstall',
  ), // Launcher "Uninstall" shortcut: Sorry + Why-uninstall screens (Language / large layout).

  // Count-wise interstitials (no preload): every `<key>_count`-th trigger, 1 = every trigger.
  interstitialHome('int_home'), // Home header cards (Sticker / Island / Pet / Customize) + View More buttons
  interstitialViewMore('int_viewmore'), // opening a battery from the View More screen
  interstitialBattery('int_battery'), // shared Home + View More battery-tap counter
  interstitialSubscriptionClose('int_sub_close'), // every unpurchased paywall close, no count/preload
  interstitialIsland('int_island'), // Island screen: Setting / Island / Position buttons
  interstitialCustomize('int_custom'), // any Customize-tab card — FIRST tap always, then every N-th (1, 3, 5…)
  interstitialIcon('int_icon'), // Status bar editor → Customize Icon tile: only the 2nd tap (static)
  interstitialBackground('int_bg'), // Theme → "See More" backgrounds
  interstitialAccess('int_access'), // Accessibility sheet → Agree
  interstitialUninstall('int_uninstall'), // Why-uninstall screen → Uninstall, before opening App info
  rewardedUnlock('rew_free'), // "Get it Free" on every Apply's unlock sheet
  appOpen('open_ad');

  final String key;
  const AdKey(this.key);
}

/// Native ad layout (reference app). [factoryId] = the Android layout registered in MainActivity
/// (`LayoutNativeAdFactory`, `res/layout/native_ad_*.xml`); null = Google's medium template.
enum NativeStyle {
  /// Compact row: icon, "Ad" + headline, body, gradient CTA on the right (sheets, editors).
  small('adSmall', 88),

  /// Sticker bottom native: compact loading strip, expanded media, then user-collapsed row.
  collapsible('adCollapsible', 288),

  /// Meowdoku's small (splash): icon, headline over "Ad" + 1-line body, CTA on the right. 72 high.
  compact('adCompact', 72),

  /// Media on the left half, headline/body + big gradient CTA on the right (Home, Customize, Setting).
  media('adMedia', 190),

  /// nutrition_tracker's default medium: icon + "Ad" + headline, body, square media on the right, full-width
  /// gradient CTA (Onboarding).
  bottom('adBottom', 216),

  /// Meowdoku's default medium: icon + "Ad"/headline/body, full-width media, full-width CTA (Language).
  large('adLarge', 284),

  /// Full-screen onboarding page (reference look): big media on top, icon + "Ad" + headline, body, full CTA.
  full('adFull', 0);

  final String? factoryId;

  /// Slot height in real dp (unscaled), a little above the layout's own content height:
  /// compact 68 · small 72 · media ~146 · bottom 208 · large ~252 (media grows into the extra).
  final double height;
  const NativeStyle(this.factoryId, this.height);

  double get loadingHeight => this == collapsible ? small.height : height;
}

extension AdKeyStyle on AdKey {
  NativeStyle get nativeStyle => switch (this) {
    AdKey.nativeHome ||
    AdKey.nativeSearch ||
    AdKey.nativeFavorites ||
    AdKey.nativeUnlock ||
    AdKey.nativeIslandSheet ||
    AdKey.nativeEditor ||
    AdKey.nativeStatusBar ||
    AdKey.nativeCustomize ||
    AdKey.nativeStickerLib ||
    AdKey.nativeViewMore ||
    AdKey.nativePetLib ||
    AdKey.nativeBackgrounds ||
    AdKey.nativeTroll ||
    AdKey.nativeNotch ||
    AdKey.nativeSetting ||
    AdKey.nativePermission => NativeStyle.media,
    AdKey.nativeLanguage ||
    AdKey.nativeLanguagePicked ||
    AdKey.nativeLanguageEnglish ||
    AdKey.nativeLanguageEnglishPicked ||
    AdKey.nativeIcon ||
    AdKey.nativeExit ||
    AdKey.nativeUninstall => NativeStyle.large,
    AdKey.nativeOb1 || AdKey.nativeOb2 || AdKey.nativeOb3 => NativeStyle.bottom,
    AdKey.nativeObFull => NativeStyle.full,
    AdKey.nativeSplash => NativeStyle.small,
    AdKey.nativeStickerExpanded => NativeStyle.collapsible,
    _ => NativeStyle.small,
  };
}

/// How a tap-triggered interstitial's counter decides (`<key>_count` = N in `initialFlowAds`).
enum CountMode {
  /// Every N-th trigger (N, 2N, 3N…); N = 1 → every trigger.
  everyNth,

  /// The first trigger always, then every N-th after it (N = 2 → 1, 3, 5…).
  firstThenEveryNth,

  /// Only the 2nd trigger of the session, once (static, no count in config).
  secondOnly,
}
