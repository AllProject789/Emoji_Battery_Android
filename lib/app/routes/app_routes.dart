part of 'app_pages.dart';

/// Navigate with `Get.toNamed(Routes.editor)`. Arguments are documented per route.
abstract class Routes {
  Routes._();
  static const splash = _Paths.splash;

  /// args: `{'fromSettings': true}` when opened from Setting (pops back instead of → onboarding).
  static const language = _Paths.language;
  static const languageRegion = _Paths.languageRegion;
  static const onboarding = _Paths.onboarding;

  /// Shown over the app when it comes back from the background (covers the app-open ad).
  static const welcomeBack = _Paths.welcomeBack;

  /// Full-screen RevenueCat dashboard paywall with our delayed close X. args: `{'source': String, 'offering': Offering}`.
  static const paywall = _Paths.paywall;

  /// Shell with Home / Customize / Setting tabs.
  static const main = _Paths.main;

  /// "View More" grid. args: `{'categoryId': 'trending'}`
  static const category = _Paths.category;
  static const search = _Paths.search;
  static const favorites = _Paths.favorites;

  /// Status Bar Custom editor. args (optional): `{'itemId': 'battery_trending_03'}` to preselect.
  static const editor = _Paths.editor;
  static const troll = _Paths.troll;
  static const animation = _Paths.animation;
  static const notch = _Paths.notch;

  /// One Customize Icon screen. args: `{'icon': StatusIcon, 'config': StatusBarConfig}`;
  /// pops with the edited StatusBarConfig on ✓, null on back.
  static const iconSettings = _Paths.iconSettings;

  /// Theme → See More: all backgrounds. args: `{'selectedId': 'bg_03'}`; returns the picked id.
  static const backgrounds = _Paths.backgrounds;

  /// 3-step guide to turn on the Accessibility service (after Agree on the permission sheet).
  static const howToEnable = _Paths.howToEnable;
  static const notAllowed = _Paths.notAllowed;

  /// Launcher "Uninstall" shortcut: Sorry screen → (Still want to uninstall) → Why-uninstall screen.
  static const uninstall = _Paths.uninstall;
  static const uninstallReason = _Paths.uninstallReason;
  static const gesture = _Paths.gesture;

  /// Sticker screen (Home → Sticker, Customize → Status Bar Stickers).
  static const sticker = _Paths.sticker;

  /// View More sticker grid. args: `{'max': int, 'categoryId': String}`; pops with picked ids.
  static const stickerLibrary = _Paths.stickerLibrary;

  /// Pet On Screen ("Get Your Pet"), Home first-row card.
  static const pet = _Paths.pet;

  /// View More pet grid (reuses the already-registered PetController; no args/result).
  static const petLibrary = _Paths.petLibrary;

  /// Dynamic Island (Home first-row card).
  static const island = _Paths.island;
}

abstract class _Paths {
  _Paths._();
  static const splash = '/splash';
  static const language = '/language';
  static const languageRegion = '/language-region';
  static const onboarding = '/onboarding';
  static const welcomeBack = '/welcome-back';
  static const paywall = '/paywall';
  static const main = '/main';
  static const category = '/category';
  static const search = '/search';
  static const favorites = '/favorites';
  static const editor = '/editor';
  static const troll = '/troll';
  static const animation = '/animation';
  static const notch = '/notch';
  static const iconSettings = '/icon-settings';
  static const backgrounds = '/backgrounds';
  static const howToEnable = '/how-to-enable';
  static const notAllowed = '/not-allowed';
  static const uninstall = '/uninstall';
  static const uninstallReason = '/uninstall-reason';
  static const gesture = '/gesture';
  static const sticker = '/sticker';
  static const stickerLibrary = '/sticker-library';
  static const pet = '/pet';
  static const petLibrary = '/pet-library';
  static const island = '/dynamic-island';
}
