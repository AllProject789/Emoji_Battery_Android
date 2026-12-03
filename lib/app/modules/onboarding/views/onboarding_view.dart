import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/app_image.dart';
import '../../../Widgets/battery_glyph.dart';
import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/custom_btn.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../Widgets/tap_effect.dart';
import '../../../data/onboarding_strings.dart';
import '../../../data/services/ad_service.dart';
import '../../../data/services/remote_config_service.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/onboarding_controller.dart';
import 'onboarding_full_ad_page.dart';

/// 04_onboarding: 3 pages of full-bleed illustration + title/subtitle,
/// dots + Next / Get Started, native ad at the bottom.
class OnboardingView extends GetView<OnboardingController> {
  const OnboardingView({super.key});

  /// Room reserved at the bottom of the page for title + subtitle (the longest case: 2-line title).
  static const _textBlockHeight = 108.0;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // No way out while the full-screen ad is loading or counting down.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !(controller.adActive.value && !controller.adCanLeave.value)) controller.back();
      },
      child: GradientScaffold(
        safeTop: false,
        body: Stack(
          children: [
            Positioned.fill(child: _content()),
            // Full-screen native: a real swipe page that slides in over everything (see OnboardingFullAd).
            if (controller.hasAdPage) Positioned.fill(child: OnboardingFullAd(controller: controller)),
          ],
        ),
      ),
    );
  }

  Widget _content() {
    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              // Pictures cross-fade (following the swipe) behind the text → no seam between two images.
              // Fixed picture area (same for every page): everything above the text block.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                bottom: _textBlockHeight.h,
                child: IgnorePointer(child: _CrossfadeArt(controller: controller)),
              ),
              Obx(() {
                final canLeaveAd = controller.adCanLeave.value;
                return PageView.builder(
                  controller: controller.pageController,
                  physics: controller.hasAdPage && !canLeaveAd
                      ? const _OnboardingPagePhysics()
                      : const PageScrollPhysics(),
                  onPageChanged: controller.onPageChanged,
                  itemCount: controller.pagerCount,
                  itemBuilder: (_, i) {
                    // The ad page is drawn full-screen by OnboardingFullAd; the pager only provides its swipe.
                    if (controller.hasAdPage && i == OnboardingController.adIndex) return const SizedBox.shrink();
                    return _PageContent(page: OnboardingController.pages[controller.obPageOf(i)]);
                  },
                );
              }),
            ],
          ),
        ),
        _BottomControls(controller: controller),
        ValueListenableBuilder<int>(
          valueListenable: RemoteConfigService.revision,
          builder: (_, _, _) => Obx(() {
            final key = OnboardingController.adKeys[controller.page.value];
            if (!(AdService.maybe?.willShow(key) ?? false)) return SizedBox(height: 18.h);
            return Padding(
              padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 8.h),
              child: NativeAdCard(
                placement: key,
                height: 140,
                showPlaceholder: false,
                instantSwap: true,
                cacheNextOnLeave: false,
                reserveSpaceOnFailure: true,
                // No re-request on the last page: its first ad keeps its slot (and its impression) until onboarding ends.
                suspended: controller.adActive.value || controller.page.value == OnboardingController.pages.length - 1,
              ),
            );
          }),
        ),
      ],
    );
  }
}

/// Stop a drag/fling at the ad boundary before it can skip a whole pager page.
/// Blocking only overlay gestures is too late for a drag begun on onboarding 2.
class _OnboardingPagePhysics extends PageScrollPhysics {
  const _OnboardingPagePhysics({super.parent});

  @override
  _OnboardingPagePhysics applyTo(ScrollPhysics? ancestor) => _OnboardingPagePhysics(parent: buildParent(ancestor));

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    final boundary = OnboardingController.adIndex * position.viewportDimension;
    // An already-finished page beyond the ad must remain usable after config updates.
    if (position.pixels > boundary + precisionErrorTolerance) {
      return super.applyBoundaryConditions(position, value);
    }
    if (value > boundary) return value - boundary;
    if ((position.pixels - boundary).abs() <= precisionErrorTolerance && value < boundary) {
      return value - position.pixels;
    }
    return super.applyBoundaryConditions(position, value);
  }
}

/// Draws the three pictures stacked; the current page's picture is opaque and the next one fades in with the swipe
/// progress, so there is never a hard edge between two pictures.
class _CrossfadeArt extends StatelessWidget {
  const _CrossfadeArt({required this.controller});
  final OnboardingController controller;

  Widget _art(OnboardingPage page) => AppImage(
    page.image,
    fit: BoxFit.cover,
    // All pictures share one layout: empty sky on top (status bar), subject upper-middle, calm clouds below.
    // Top-aligned so only the empty cloud can ever be cropped.
    alignment: Alignment.topCenter,
    width: double.infinity,
    height: double.infinity,
    fallback: _FallbackArt(page: page),
  );

  @override
  Widget build(BuildContext context) {
    final pages = OnboardingController.pages;
    // Pictures are 1080x1300. On tall/narrow phones the area is taller than that ratio: BoxFit.cover would crop the
    // SIDES, so the picture is drawn at full width instead (never cropped sideways) and fades into the background.
    return LayoutBuilder(
      builder: (context, box) {
        final fullWidthHeight = box.maxWidth * 1300 / 1080;
        final tall = fullWidthHeight < box.maxHeight;
        final art = _fadedArt(pages);
        if (!tall) return art;
        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(width: box.maxWidth, height: fullWidthHeight, child: art),
        );
      },
    );
  }

  Widget _fadedArt(List<OnboardingPage> pages) {
    return ShaderMask(
      // Soft fade of the illustration into the page background.
      blendMode: BlendMode.dstIn,
      shaderCallback: (r) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: [0.75, 1],
        colors: [AppColors.black, Colors.transparent],
      ).createShader(r),
      child: AnimatedBuilder(
        animation: controller.pageController,
        builder: (_, _) {
          final pc = controller.pageController;
          final raw = (pc.hasClients ? pc.page : null) ?? controller.page.value.toDouble();
          final p = controller.artPosition(raw).clamp(0.0, (pages.length - 1).toDouble());
          final lower = p.floor();
          final upper = (lower + 1).clamp(0, pages.length - 1);
          final t = p - lower;
          return Stack(
            fit: StackFit.expand,
            children: [
              _art(pages[lower]),
              if (upper != lower && t > 0.001) Opacity(opacity: t, child: _art(pages[upper])),
            ],
          );
        },
      ),
    );
  }
}

/// One onboarding page's TEXT (title + subtitle), pinned to the bottom; the picture is drawn behind it.
class _PageContent extends StatelessWidget {
  const _PageContent({required this.page});
  final OnboardingPage page;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Expanded(child: SizedBox.shrink()),
        Padding(
          padding: EdgeInsets.fromLTRB(20.w, 6.h, 20.w, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(page.title, maxLines: 2, style: AppTextStyles.heading())
                  .animate()
                  .fadeIn(delay: 120.ms, duration: AppMotion.medium)
                  .slideX(begin: 0.15, curve: Curves.easeOutCubic),
              SizedBox(height: 8.h),
              Text(page.subtitle, maxLines: 2, style: AppTextStyles.body(fontSize: 15))
                  .animate()
                  .fadeIn(delay: 220.ms, duration: AppMotion.medium)
                  .slideX(begin: 0.15, curve: Curves.easeOutCubic),
            ],
          ),
        ),
      ],
    );
  }
}

/// Drawn stand-in for the onboarding illustration: pastel gradient, a big
/// floating battery with the page emoji and a few decorations.
class _FallbackArt extends StatelessWidget {
  const _FallbackArt({required this.page});
  final OnboardingPage page;

  static const _decoPositions = <Alignment>[
    Alignment(-0.8, -0.65),
    Alignment(0.8, -0.75),
    Alignment(-0.75, 0.55),
    Alignment(0.75, 0.45),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(gradient: page.gradient),
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            for (var i = 0; i < page.decorations.length && i < _decoPositions.length; i++)
              Align(
                alignment: _decoPositions[i],
                child: Text(page.decorations[i], style: AppTextStyles.heading(fontSize: 30))
                    .animate(onPlay: (a) => a.repeat(reverse: true), delay: (i * 250).ms)
                    .moveY(begin: 0, end: -8.h, duration: 1600.ms, curve: Curves.easeInOut)
                    .scaleXY(begin: 0.9, end: 1.08, duration: 1600.ms),
              ),
            Center(
              child:
                  Container(
                        width: 230.r,
                        height: 230.r,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.white.withValues(alpha: 0.55),
                          boxShadow: AppShadows.soft,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: BatteryGlyph(
                            color: page.batteryColor,
                            level: page.level,
                            emoji: page.emoji,
                            showPercent: true,
                            width: 180.r,
                          ),
                        ),
                      )
                      .animate()
                      .fadeIn(duration: AppMotion.slow)
                      .scaleXY(begin: 0.8, curve: Curves.easeOutBack, duration: AppMotion.slow),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomControls extends StatelessWidget {
  const _BottomControls({required this.controller});
  final OnboardingController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 10.h, 16.w, 0),
      child: SizedBox(
        height: 44.h,
        child: Obx(() {
          final current = controller.page.value;
          final last = controller.isLast;
          return Row(
            children: [
              for (var i = 0; i < OnboardingController.pages.length; i++)
                AnimatedContainer(
                  duration: AppMotion.medium,
                  curve: Curves.easeOutCubic,
                  margin: EdgeInsets.only(right: 6.w),
                  width: i == current ? 22.w : 8.r,
                  height: 8.r,
                  decoration: BoxDecoration(
                    color: i == current ? AppColors.primary : AppColors.lilac,
                    borderRadius: BorderRadius.circular(AppRadii.pill.r),
                  ),
                ),
              const Spacer(),
              AnimatedSwitcher(
                duration: AppMotion.medium,
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: ScaleTransition(scale: a, child: child),
                ),
                child: last
                    ? AppGradientButton(
                        key: const ValueKey('start'),
                        title: OnboardingStrings.getStarted,
                        expand: false,
                        height: 42,
                        fontSize: 16,
                        onPressed: controller.finish,
                      )
                    : TapEffect(
                        key: const ValueKey('next'),
                        onTap: controller.next,
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 6.h),
                          child: Text(
                            OnboardingStrings.next,
                            style: AppTextStyles.subtitle(color: AppColors.primary, fontSize: 18),
                          ),
                        ),
                      ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
