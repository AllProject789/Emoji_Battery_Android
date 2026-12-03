/// Centralized asset paths — one place to change per image.
///
/// Images are generated with Codex (see docs/codex/ASSET_PROMPTS.md). Until a file
/// exists, `AppImage` renders a drawn fallback, so the app runs without any art.
/// Catalog item art (batteries, emojis, backgrounds...) is NOT listed here — its
/// paths come from `MockCatalog` (lib/app/data/mock_catalog.dart).
class AppIcons {
  AppIcons._();

  // Home first-row feature cards (ChatGPT art, tools/sheets/done/feature_cards.png)
  static const featureSticker = 'assets/images/home/feature_sticker.webp';
  static const featureIsland = 'assets/images/home/feature_island.webp';
  static const featurePet = 'assets/images/home/feature_pet.webp';
  static const featureCustomize = 'assets/images/home/feature_customize.webp';

  /// Launcher "Uninstall" shortcut, Sorry screen illustration (ChatGPT art, assets/images/uninstall/).
  static const uninstallSorry = 'assets/images/uninstall/sorry.webp';

  // Lottie
  static const scrollHandLottie = 'assets/lottie/scroll_hand.json';
  static const viewMoreLottie = 'assets/lottie/view_more.json';

  /// Splash loader: san_paul on LottieFiles (free, Lottie Simple License), resized + recoloured.
  static const splashLoaderLottie = 'assets/lottie/splash_loader.json';

  // Ad-loading artwork (generated from the selected Cloud Battery Buddy concept).
  static const adLoadingBackground = 'assets/images/common/ad_loading_background.webp';
  static const adLoadingMascot = 'assets/images/common/ad_loading_mascot.webp';

  // Brand
  static const appIcon = 'assets/images/brand/app_icon.webp';
  static const reviewStarHug = 'assets/images/common/review_star_hug.webp';
  static const splashBackground = 'assets/images/brand/splash_bg.webp';

  // Onboarding (full-bleed illustrations, top ~60% of screen)
  static const onboarding1 = 'assets/images/onboarding/onb_1.webp';
  static const onboarding2 = 'assets/images/onboarding/onb_2.webp';
  static const onboarding3 = 'assets/images/onboarding/onb_3.webp';

  // Customize tab bento cards
  static const cardStatusBar = 'assets/images/customize/card_status_bar.webp';
  static const cardNotch = 'assets/images/customize/card_notch.webp';
  static const cardTroll = 'assets/images/customize/card_troll.webp';
  static const cardAnimation = 'assets/images/customize/card_animation.webp';
  // Customize tab illustrated cards (ChatGPT, tools/sheets/done/customize_cards.png)
  static const customizeStatusBar = 'assets/images/customize/art_status_bar.webp';
  static const customizeNotch = 'assets/images/customize/art_notch.webp';
  static const customizeStickers = 'assets/images/customize/art_stickers.webp';
  static const customizeAnimation = 'assets/images/customize/art_animation_wide.webp';
  static const cardStickers = 'assets/images/customize/card_stickers.webp';

  // Setting tab
  static const discardIcon = 'assets/images/common/discard_icon.webp';
  static const crownIcon = 'assets/images/common/crown_icon.webp';
  static const premiumCrown = 'assets/images/settings/premium_crown.webp';

  // How to enable guide (ChatGPT art, see docs/codex/CHATGPT_APP.md)
  static const howToHand = 'assets/images/common/how_to_hand.webp';
  static const howToMascot = 'assets/images/common/how_to_mascot.webp';

  // Empty states
  static const emptyFavorites = 'assets/images/common/empty_favorites.webp';
  static const emptySearch = 'assets/images/common/empty_search.webp';
}
