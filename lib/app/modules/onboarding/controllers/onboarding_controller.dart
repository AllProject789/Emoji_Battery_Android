import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../data/ad_keys.dart';
import '../../../data/onboarding_strings.dart';
import '../../../data/services/ad_service.dart';
import '../../../data/services/storage_service.dart';
import '../../../routes/app_pages.dart';
import '../../main/controllers/main_controller.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_icons.dart';
import '../../../data/services/analytics_events.dart';
import '../../../data/services/analytics_service.dart';

/// One onboarding page: illustration + copy + fallback art description.
class OnboardingPage {
  const OnboardingPage({
    required this.image,
    required this.title,
    required this.subtitle,
    required this.gradient,
    required this.batteryColor,
    required this.emoji,
    required this.level,
    required this.decorations,
  });

  final String image;
  final String title;
  final String subtitle;

  // Fallback art (used until the Codex illustration exists).
  final Gradient gradient;
  final Color batteryColor;
  final String emoji;
  final double level;
  final List<String> decorations;
}

class OnboardingController extends GetxController {
  final pageController = PageController();
  final RxInt page = 0.obs;

  static List<OnboardingPage> get pages => [
    OnboardingPage(
      image: AppIcons.onboarding1,
      title: OnboardingStrings.title1,
      subtitle: OnboardingStrings.subtitle1,
      gradient: AppGradients.pinkCard,
      batteryColor: AppColors.secondary,
      emoji: '🐰',
      level: 0.85,
      decorations: ['💗', '✨', '⭐', '💕'],
    ),
    OnboardingPage(
      image: AppIcons.onboarding2,
      title: OnboardingStrings.title2,
      subtitle: OnboardingStrings.subtitle2,
      gradient: AppGradients.sky,
      batteryColor: AppColors.primary,
      emoji: '🐱',
      level: 0.6,
      decorations: ['🎨', '🌈', '✨', '💜'],
    ),
    OnboardingPage(
      image: AppIcons.onboarding3,
      title: OnboardingStrings.title3,
      subtitle: OnboardingStrings.subtitle3,
      gradient: AppGradients.page,
      batteryColor: AppColors.success,
      emoji: '😜',
      level: 1.0,
      decorations: ['😂', '⚡', '🎉', '💯'],
    ),
  ];

  /// One native per page; the slot is replaced as the page changes.
  static const adKeys = [AdKey.nativeOb1, AdKey.nativeOb2, AdKey.nativeOb3];

  @override
  void onInit() {
    super.onInit();
    // Page 1 + 2 natives were preloaded on Language; on the first page: the full-screen native page.
    // (nat_ob2 again only as a fallback — a cached / in-flight preload is never requested twice.)
    final ads = AdService.maybe;
    ads?.preloadNative(AdKey.nativeObFull);
    ads?.preloadNative(AdKey.nativeOb2);
  }

  /// The full-screen native is a real swipe page between onboarding 2 and 3 (pages: ob1, ob2, AD, ob3) whenever its
  /// placement will run; the dots stay three (they follow [page], the onboarding page, not the pager index).
  late final bool hasAdPage = AdService.maybe?.willShow(AdKey.nativeObFull) ?? false;
  static const adIndex = 2;
  int get pagerCount => pages.length + (hasAdPage ? 1 : 0);

  /// True while the pager sits on the ad page; [adCanLeave] flips when its countdown ends (or the ad failed).
  final RxBool adActive = false.obs;
  final RxBool adCanLeave = false.obs;

  bool get isLast => page.value == pages.length - 1 && !adActive.value;

  /// Pager index → onboarding page (the ad page keeps the previous page's dot).
  int obPageOf(int pagerIndex) => !hasAdPage || pagerIndex <= 1 ? pagerIndex : pagerIndex - 1;

  /// Which picture is behind (fractional while swiping): the ad page is full-screen, so the art only changes under it.
  double artPosition(double pagerPage) {
    if (!hasAdPage) return pagerPage;
    if (pagerPage <= 1) return pagerPage;
    return pagerPage < adIndex ? 1.0 : (pagerPage - 1).clamp(1.0, 2.0);
  }

  void onPageChanged(int i) {
    if (hasAdPage && i == adIndex) {
      adActive.value = true;
      return;
    }
    adActive.value = false;
    final ob = obPageOf(i);
    page.value = ob;
    AnalyticsService.logEvent(AnalyticsEvents.onboardingPage(ob + 1));
    // On page 2: preload page 3's native.
    if (ob == 1) AdService.maybe?.preloadNative(AdKey.nativeOb3);
    // On page 3: Home's native, so Home opens with its ad ready.
    if (ob == 2) AdService.maybe?.preloadNative(AdKey.nativeHome);
  }

  Future<void> next() async {
    if (isLast) return finish();
    if (adActive.value && !adCanLeave.value) return;
    await pageController.nextPage(duration: AppMotion.slow, curve: Curves.easeInOutCubic);
  }

  /// System back: previous page; first page → leave the app.
  Future<void> back() async {
    if (pageController.hasClients && (pageController.page ?? 0) > 0.5) {
      await pageController.previousPage(duration: AppMotion.slow, curve: Curves.easeInOutCubic);
    } else {
      SystemNavigator.pop();
    }
  }

  Future<void> finish() async {
    await StorageService.setOnboardingDone();
    // First launch only: Home opens with the Accessibility permission sheet already up.
    Get.offAllNamed(Routes.main, arguments: {MainShellController.askAccessibilityArg: true});
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}
