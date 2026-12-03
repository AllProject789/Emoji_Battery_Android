import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';

import '../../../Widgets/app_image.dart';
import '../../../Widgets/battery_glyph.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../data/ad_keys.dart';
import '../../../data/splash_strings.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/splash_controller.dart';

/// 01_splash: pastel cloud background, mascot on a pink 85% battery, title,
/// ad notice + progress bar at the bottom.
class SplashView extends GetView<SplashController> {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgTop,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _SplashBackground(),
          SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 8),
                const _Mascot(),
                SizedBox(height: 18.h),
                ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (r) => AppGradients.brand.createShader(r),
                      child: Text(
                        SplashStrings.title,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.heading(color: Colors.white, fontSize: 28),
                      ),
                    )
                    .animate()
                    .fadeIn(delay: 250.ms, duration: AppMotion.slow)
                    .slideY(begin: 0.4, curve: Curves.easeOutCubic)
                    // Same gentle float loop as the logo.
                    .animate(onPlay: (a) => a.repeat(reverse: true))
                    .moveY(begin: 0, end: -10.h, duration: 1400.ms, curve: Curves.easeInOut),
                const Spacer(flex: 7),
                Obx(
                  () => Text(
                    controller.showAdNotice ? SplashStrings.adNotice : SplashStrings.loading,
                    style: AppTextStyles.body(color: AppColors.textSecondary, fontSize: 14),
                  ),
                ).animate().fadeIn(delay: 400.ms, duration: AppMotion.slow),
                SizedBox(height: 12.h),
                Padding(
                  padding: EdgeInsets.zero,
                  child: _ProgressBar(animation: controller.progress),
                ),
                SizedBox(height: 16.h),
                // Reserve the Small native's fixed dp height so SDK init/load cannot move the loader.
                Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 8.h),
                  child: SizedBox(
                    height: AdKey.nativeSplash.nativeStyle.height,
                    width: double.infinity,
                    child: Obx(
                      () => controller.showAdNotice
                          ? const NativeAdCard(
                              placement: AdKey.nativeSplash,
                              showPlaceholder: false,
                              shimmerAfterInit: true,
                              cacheNextOnLeave: false,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Soft pastel wash (sky-lilac → pink → butter) with a few twinkling sparkles — light like the reference,
/// so the title and loader always read. (The old busy cloud picture is no longer used here.)
class _SplashBackground extends StatelessWidget {
  const _SplashBackground();

  static const _wash = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFD9E3FF), Color(0xFFEFD9FF), Color(0xFFFFD9EE), Color(0xFFFFEFD6)],
    stops: [0, 0.38, 0.72, 1],
  );

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(decoration: BoxDecoration(gradient: _wash)),
        // Soft light blooms for depth.
        Positioned(
          top: -80.h,
          left: -60.w,
          child: _Bloom(size: 320.w, color: Colors.white.withValues(alpha: 0.55)),
        ),
        Positioned(
          bottom: -120.h,
          right: -80.w,
          child: _Bloom(size: 380.w, color: const Color(0xFFFFF3C9).withValues(alpha: 0.7)),
        ),
        const _Sparkles(),
      ],
    );
  }
}

class _Bloom extends StatelessWidget {
  const _Bloom({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
    ),
  );
}

/// Softly twinkling sparkles / hearts scattered over the fallback background.
class _Sparkles extends StatelessWidget {
  const _Sparkles();

  static const _items = <(double, double, String, double, int)>[
    // (x 0..1, y 0..1, glyph, size, delay ms)
    (0.12, 0.10, '✦', 18, 0),
    (0.82, 0.14, '✧', 20, 400),
    (0.20, 0.30, '✧', 14, 900),
    (0.88, 0.36, '✦', 14, 200),
    (0.08, 0.58, '✦', 12, 700),
    (0.78, 0.62, '✧', 16, 1100),
    (0.30, 0.74, '✦', 16, 500),
    (0.90, 0.82, '✦', 12, 1300),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) => Stack(
        children: [
          for (final (x, y, glyph, size, delay) in _items)
            Positioned(
              left: c.maxWidth * x,
              top: c.maxHeight * y,
              child:
                  Text(
                        glyph,
                        style: AppTextStyles.body(
                          fontSize: size,
                          color: glyph == '✧' ? AppColors.pinkSoft : AppColors.white,
                        ),
                      )
                      .animate(onPlay: (a) => a.repeat(reverse: true), delay: delay.ms)
                      .fade(begin: 0.25, end: 1, duration: 1400.ms, curve: Curves.easeInOut)
                      .scaleXY(begin: 0.7, end: 1.1, duration: 1400.ms, curve: Curves.easeInOut),
            ),
        ],
      ),
    );
  }
}

class _Mascot extends StatelessWidget {
  const _Mascot();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
          borderRadius: BorderRadius.circular(44.r),
          child: AppImage(
            AppIcons.appIcon,
            width: 210.w,
            height: 210.w,
            fit: BoxFit.cover,
            fallback: FittedBox(
              fit: BoxFit.scaleDown,
              child: BatteryGlyph(
                color: AppColors.secondary,
                level: 0.85,
                emoji: '🐻',
                showPercent: true,
                width: 210.w,
              ),
            ),
          ),
        )
        .animate()
        .fadeIn(duration: AppMotion.slow)
        .scaleXY(begin: 0.7, curve: Curves.easeOutBack, duration: AppMotion.slow)
        // Gentle float loop (separate controller so it repeats forever).
        .animate(onPlay: (a) => a.repeat(reverse: true))
        .moveY(begin: 0, end: -10.h, duration: 1400.ms, curve: Curves.easeInOut);
  }
}

/// Loader = the LottieFiles "loading" bar (white track + pink sweep). Driven by our own controller so the speed is
/// calm (1.8 s per sweep) and the loop is seamless (the bar enters/leaves fully off the track).
/// Falls back to the plain progress bar if the file is missing.
class _ProgressBar extends StatefulWidget {
  const _ProgressBar({required this.animation});
  final Animation<double> animation;

  @override
  State<_ProgressBar> createState() => _ProgressBarState();
}

class _ProgressBarState extends State<_ProgressBar> with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))
    ..repeat();

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = 260.w;
    return Lottie.asset(
      AppIcons.splashLoaderLottie,
      controller: _sweep,
      width: w,
      height: w * 22 / 540,
      fit: BoxFit.fill,
      errorBuilder: (_, _, _) => _PlainBar(animation: widget.animation),
    );
  }
}

/// Fallback white track + brand-gradient fill.
class _PlainBar extends StatelessWidget {
  const _PlainBar({required this.animation});
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final h = 10.h;
    return Container(
      height: h,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(AppRadii.pill.r),
        boxShadow: AppShadows.soft,
      ),
      child: LayoutBuilder(
        builder: (_, box) => AnimatedBuilder(
          animation: animation,
          builder: (_, _) {
            final w = (box.maxWidth * animation.value).clamp(h, box.maxWidth);
            return Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: w,
                height: h,
                decoration: BoxDecoration(
                  gradient: AppGradients.brand,
                  borderRadius: BorderRadius.circular(AppRadii.pill.r),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
