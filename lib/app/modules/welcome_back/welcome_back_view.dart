import '../../data/app_strings.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';

import '../../Widgets/common_widgets.dart';
import '../../data/services/ad_service.dart';
import '../../data/ad_keys.dart';
import '../../data/services/remote_config_service.dart';
import '../../routes/app_pages.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// "Welcome back" screen shown when the app returns from the background: the shy bunny, a title and a soft
/// loader. It stays at least ~1.6 s, shows the app-open ad when that placement is on, then closes itself.
class WelcomeBackView extends StatefulWidget {
  const WelcomeBackView({super.key});

  @override
  State<WelcomeBackView> createState() => _WelcomeBackViewState();
}

class _WelcomeBackViewState extends State<WelcomeBackView> with SingleTickerProviderStateMixin {
  Timer? _intro;
  late final AnimationController _dots = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
    ..repeat();

  @override
  void initState() {
    super.initState();
    RemoteConfigService.revision.addListener(_configChanged);
    _intro = Timer(const Duration(milliseconds: 1600), () => unawaited(_run()));
  }

  void _configChanged() {
    final ads = AdService.maybe;
    if ((ads?.willShow(AdKey.appOpen) ?? false) || (ads?.showingFullScreen ?? false)) return;
    _intro?.cancel();
    if (mounted && Get.currentRoute == Routes.welcomeBack) Get.back<void>();
  }

  @override
  void dispose() {
    RemoteConfigService.revision.removeListener(_configChanged);
    _intro?.cancel();
    _dots.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    if (!mounted) return;
    await AdService.maybe?.showAppOpenOnReturn();
    if (mounted) Get.back<void>();
  }

  Widget _sparkle(double size, {double? left, double? right, double? top, double? bottom, int delay = 0}) {
    return Positioned(
      left: left?.w,
      right: right?.w,
      top: top?.h,
      bottom: bottom?.h,
      child:
          Icon(
                Icons.auto_awesome_rounded,
                size: size.w,
                color: AppColors.white,
                shadows: const [
                  Shadow(color: AppColors.pinkSoft, blurRadius: 10),
                  Shadow(color: AppColors.lilacStrong, blurRadius: 6),
                ],
              )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .fadeIn(delay: delay.ms, duration: 700.ms)
              .scaleXY(begin: 0.7, end: 1.1, duration: 900.ms),
    );
  }

  Widget _loader() {
    return AnimatedBuilder(
      animation: _dots,
      builder: (_, _) {
        final active = (_dots.value * 3).floor().clamp(0, 2);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              AnimatedContainer(
                duration: AppMotion.fast,
                margin: EdgeInsets.symmetric(horizontal: 7.w),
                width: 20.w,
                height: 20.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: i == active ? AppGradients.brand : null,
                  color: i == active ? null : AppColors.pinkSoft.withValues(alpha: i == (active + 1) % 3 ? 0.9 : 0.6),
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final art = 250.w;
    return PopScope(
      canPop: false,
      child: GradientScaffold(
        // Fill the available body so the page gradient never follows the illustration's narrower width.
        // GradientScaffold already keeps the content inside the system safe areas.
        body: SizedBox.expand(
          child: Column(
            children: [
              const Spacer(flex: 3),
              SizedBox(
                width: 300.w,
                height: 290.w,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                          width: 250.w,
                          height: 250.w,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                AppColors.lilac.withValues(alpha: 0.95),
                                AppColors.lilacStrong.withValues(alpha: 0.55),
                              ],
                              stops: const [0.55, 1],
                            ),
                            boxShadow: [
                              BoxShadow(color: AppColors.lilacStrong.withValues(alpha: 0.45), blurRadius: 40),
                            ],
                          ),
                        )
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .scaleXY(begin: 0.97, end: 1.03, duration: 1400.ms),
                    Lottie.asset(
                      'assets/lottie/welcome_bunny.json',
                      width: art,
                      height: art,
                      repeat: true,
                      errorBuilder: (_, _, _) => SizedBox(width: art, height: art),
                    ),
                    _sparkle(30, left: 6, top: 18, delay: 0),
                    _sparkle(22, right: 4, top: 40, delay: 300),
                    _sparkle(18, left: 26, bottom: 70, delay: 600),
                  ],
                ),
              ),
              SizedBox(height: 14.h),
              ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (r) => AppGradients.brand.createShader(r),
                child: Text(AppStrings.welcomeBack, style: AppTextStyles.heading(color: Colors.white, fontSize: 32)),
              ).animate().fadeIn(duration: AppMotion.slow).slideY(begin: 0.3, curve: Curves.easeOutCubic),
              SizedBox(height: 6.h),
              Text(
                AppStrings.batteryWaiting,
                style: AppTextStyles.body(color: AppColors.textSecondary),
              ).animate().fadeIn(delay: 200.ms, duration: AppMotion.slow),
              const Spacer(flex: 3),
              _loader(),
              SizedBox(height: 14.h),
              Text(AppStrings.loadingAdResume, style: AppTextStyles.body(color: AppColors.textSecondary)),
              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }
}
