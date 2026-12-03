import 'package:get/get.dart';
import '../modules/paywall/bindings/paywall_binding.dart';
import '../modules/paywall/views/paywall_screen.dart';
import '../modules/gesture/bindings/gesture_binding.dart';
import '../modules/gesture/views/gesture_view.dart';

import '../modules/animation/bindings/animation_binding.dart';
import '../modules/animation/views/animation_view.dart';
import '../modules/category/bindings/category_binding.dart';
import '../modules/category/views/category_view.dart';
import '../modules/editor/bindings/editor_binding.dart';
import '../modules/editor/views/editor_view.dart';
import '../modules/favorites/bindings/favorites_binding.dart';
import '../modules/favorites/views/favorites_view.dart';
import '../modules/how_to_enable/bindings/how_to_enable_binding.dart';
import '../modules/how_to_enable/views/how_to_enable_view.dart';
import '../modules/icon_settings/bindings/icon_settings_binding.dart';
import '../modules/icon_settings/views/icon_settings_view.dart';
import '../modules/language/bindings/language_binding.dart';
import '../modules/language/views/language_view.dart';
import '../modules/language/views/language_region_view.dart';
import '../modules/language/bindings/language_region_binding.dart';
import '../modules/main/bindings/main_binding.dart';
import '../modules/main/views/main_view.dart';
import '../modules/not_allowed/bindings/not_allowed_binding.dart';
import '../modules/not_allowed/views/not_allowed_view.dart';
import '../modules/notch/bindings/notch_binding.dart';
import '../modules/notch/views/notch_view.dart';
import '../modules/onboarding/bindings/onboarding_binding.dart';
import '../modules/onboarding/views/onboarding_view.dart';
import '../modules/search/bindings/search_binding.dart';
import '../modules/search/views/search_view.dart';
import '../modules/splash/bindings/splash_binding.dart';
import '../modules/island/bindings/island_binding.dart';
import '../modules/island/views/island_view.dart';
import '../modules/pet/bindings/pet_binding.dart';
import '../modules/pet/views/pet_library_view.dart';
import '../modules/pet/views/pet_view.dart';
import '../modules/sticker/bindings/sticker_binding.dart';
import '../modules/sticker/views/sticker_library_view.dart';
import '../modules/sticker/views/sticker_view.dart';
import '../modules/splash/views/splash_view.dart';
import '../modules/welcome_back/welcome_back_view.dart';
import '../modules/backgrounds/backgrounds_view.dart';
import '../modules/uninstall/bindings/uninstall_binding.dart';
import '../modules/uninstall/views/uninstall_reason_view.dart';
import '../modules/uninstall/views/uninstall_view.dart';
import '../modules/troll/bindings/troll_binding.dart';
import '../modules/troll/views/troll_view.dart';

part 'app_routes.dart';

class AppPages {
  AppPages._();

  /// Every cold start goes through Splash — it decides language → onboarding → main.
  static const initial = Routes.splash;

  static const _t = Transition.cupertino;

  /// Any route name that is not registered (e.g. one handed over by the OS on a cold start) opens Splash,
  /// which decides where to go. Without it GetX crashes in `PageRedirect.page` (`unknownRoute!`).
  static final unknown = GetPage(
    name: '/not-found',
    page: () => const SplashView(),
    binding: SplashBinding(),
    transition: Transition.noTransition,
  );

  static final routes = [
    GetPage(
      name: _Paths.languageRegion,
      page: () => const LanguageRegionView(),
      binding: LanguageRegionBinding(),
      transition: _t,
    ),
    GetPage(
      name: _Paths.paywall,
      opaque: false, // Home/Settings keeps painting until the native paywall's first frame is committed.
      page: () => const PaywallScreen(),
      binding: PaywallBinding(),
      // Instant, no slide-up (every entry point: crown, Get Premium, unlock sheet, auto paywall).
      transition: Transition.noTransition,
      transitionDuration: Duration.zero,
    ),
    GetPage(name: _Paths.backgrounds, page: () => const BackgroundsView(), transition: _t),
    GetPage(
      name: _Paths.welcomeBack,
      page: () => const WelcomeBackView(),
      transition: Transition.noTransition,
      transitionDuration: Duration.zero,
    ),
    GetPage(name: _Paths.sticker, page: () => const StickerView(), binding: StickerBinding(), transition: _t),
    GetPage(
      name: _Paths.stickerLibrary,
      page: () => const StickerLibraryView(),
      binding: StickerLibraryBinding(),
      transition: _t,
    ),
    GetPage(name: _Paths.island, page: () => const IslandView(), binding: IslandBinding(), transition: _t),
    GetPage(name: _Paths.pet, page: () => const PetView(), binding: PetBinding(), transition: _t),
    // No binding: reuses the PetController the /pet route above still has registered.
    GetPage(name: _Paths.petLibrary, page: () => const PetLibraryView(), transition: _t),
    GetPage(name: _Paths.gesture, page: () => const GestureView(), binding: GestureBinding(), transition: _t),
    GetPage(name: _Paths.splash, page: () => const SplashView(), binding: SplashBinding()),
    GetPage(
      name: _Paths.language,
      page: () => const LanguageView(),
      binding: LanguageBinding(),
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: _Paths.onboarding,
      page: () => const OnboardingView(),
      binding: OnboardingBinding(),
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: _Paths.main,
      page: () => const MainShellView(),
      binding: MainShellBinding(),
      transition: Transition.fadeIn,
    ),
    GetPage(name: _Paths.category, page: () => const CategoryView(), binding: CategoryBinding(), transition: _t),
    GetPage(
      name: _Paths.search,
      page: () => const TemplateSearchView(),
      binding: TemplateSearchBinding(),
      transition: _t,
    ),
    GetPage(name: _Paths.favorites, page: () => const FavoritesView(), binding: FavoritesBinding(), transition: _t),
    GetPage(name: _Paths.editor, page: () => const EditorView(), binding: EditorBinding(), transition: _t),
    GetPage(name: _Paths.troll, page: () => const TrollView(), binding: TrollBinding(), transition: _t),
    GetPage(name: _Paths.animation, page: () => const AnimationFxView(), binding: AnimationFxBinding(), transition: _t),
    GetPage(name: _Paths.notch, page: () => const NotchView(), binding: NotchBinding(), transition: _t),
    GetPage(
      name: _Paths.uninstall,
      page: () => const UninstallView(),
      binding: UninstallBinding(),
      transition: Transition.noTransition,
      transitionDuration: Duration.zero,
    ),
    GetPage(
      name: _Paths.uninstallReason,
      page: () => const UninstallReasonView(),
      binding: UninstallReasonBinding(),
      transition: Transition.noTransition,
      transitionDuration: Duration.zero,
    ),
    GetPage(name: _Paths.notAllowed, page: () => const NotAllowedView(), binding: NotAllowedBinding(), transition: _t),
    GetPage(
      name: _Paths.iconSettings,
      page: () => const IconSettingsView(),
      binding: IconSettingsBinding(),
      transition: _t,
    ),
    GetPage(
      name: _Paths.howToEnable,
      page: () => const HowToEnableView(),
      binding: HowToEnableBinding(),
      transition: _t,
    ),
  ];
}
