import '../../../data/ad_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../main/controllers/main_controller.dart';

import '../../../Widgets/app_image.dart';
import '../../../Widgets/battery_glyph.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../Widgets/tap_effect.dart';
import '../../../data/customize_strings.dart';
import '../../../data/sticker_strings.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_text_styles.dart';
import '../../sticker/views/widgets/sticker_card_art.dart';
import '../controllers/customize_controller.dart';

/// Customize TAB body (lives inside the main shell — no scaffold here).
/// Bento (reference): big "Status Bar Customize" card + Notch / Status Bar Stickers, native ad,
/// Battery Troll, Animation.
class CustomizeView extends GetView<CustomizeController> {
  const CustomizeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 16.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children:
                  [
                        SizedBox(
                          height: 292.h,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: _StatusBarCard(onTap: controller.openEditor)),
                              SizedBox(width: 12.w),
                              Expanded(
                                child: Column(
                                  children: [
                                    Expanded(
                                      child: _SmallFeatureCard(
                                        title: CustomizeStrings.notchTitle,
                                        subtitle: CustomizeStrings.notchSubtitle,
                                        image: AppIcons.customizeNotch,
                                        fallback: const _NotchIconFallback(),
                                        onTap: controller.openNotch,
                                      ),
                                    ),
                                    SizedBox(height: 12.h),
                                    Expanded(
                                      child: _SmallFeatureCard(
                                        title: StickerStrings.customizeTitle,
                                        subtitle: StickerStrings.customizeSubtitle,
                                        image: AppIcons.customizeStickers,
                                        fallback: const StickerCardArt(),
                                        onTap: controller.openStickers,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 14.h),
                        NativeAdCard(
                          placement: AdKey.nativeCustomize,
                          refreshOnTab: MainShellController.tabRefresh(1),
                          height: 170,
                          margin: EdgeInsets.only(bottom: 14.h),
                        ),
                        _TrollCard(onTap: controller.openTroll),
                        SizedBox(height: 14.h),
                        SizedBox(
                          height: 165.h,
                          child: _BannerCard(
                            onTap: controller.openAnimation,
                            image: AppIcons.customizeAnimation,
                            title: CustomizeStrings.animationTitle,
                            subtitle: CustomizeStrings.animationSubtitle,
                            fallback: DecoratedBox(
                              decoration: const BoxDecoration(gradient: AppGradients.sky),
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Padding(
                                  padding: EdgeInsets.only(right: 24.w),
                                  child: Text('🐥🦄', style: TextStyle(fontSize: 34.sp)),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ]
                      .animate(interval: AppMotion.stagger)
                      .fadeIn(duration: AppMotion.medium)
                      .slideY(begin: 0.12, curve: Curves.easeOutCubic),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tall illustrated card → editor. Art fills the card; title, subtitle and CTA sit on a soft white fade.
class _StatusBarCard extends StatelessWidget {
  const _StatusBarCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _ArtCard(
      onTap: onTap,
      image: AppIcons.customizeStatusBar,
      fallback: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppGradients.pinkCard),
        child: Padding(
          padding: EdgeInsets.only(bottom: 90.h),
          child: const Center(child: _StatusBarArtFallback()),
        ),
      ),
      title: CustomizeStrings.statusBarTitle,
      subtitle: CustomizeStrings.statusBarSubtitle,
      cta: _GradientPill(title: CustomizeStrings.customizeNow),
    );
  }
}

/// Illustrated card shell: full-bleed [image] (cover), bottom white fade holding [title] / [subtitle] / [cta].
class _ArtCard extends StatelessWidget {
  const _ArtCard({
    required this.onTap,
    required this.image,
    required this.fallback,
    required this.title,
    required this.subtitle,
    this.cta,
  });

  final VoidCallback onTap;
  final String image;
  final Widget fallback;
  final String title;
  final String subtitle;
  final Widget? cta;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadii.lg.r);
    return TapEffect(
      onTap: onTap,
      scale: 0.97,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(borderRadius: radius, boxShadow: AppShadows.soft),
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: AppColors.white, width: 2),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AppImage(image, fit: BoxFit.cover, fallback: fallback),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: EdgeInsets.fromLTRB(12.w, 26.h, 12.w, 10.h),
                  decoration: BoxDecoration(
                    // Mostly opaque behind the text so bright art never fights the copy.
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0, 0.4, 1],
                      colors: [
                        AppColors.white.withValues(alpha: 0),
                        AppColors.white.withValues(alpha: 0.9),
                        AppColors.white.withValues(alpha: 0.97),
                      ],
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.subtitle(fontSize: 14).copyWith(height: 1.1),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.body(fontSize: 11, color: AppColors.textPrimary),
                      ),
                      if (cta != null) ...[SizedBox(height: 8.h), cta!],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBarArtFallback extends StatelessWidget {
  const _StatusBarArtFallback();

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              const BatteryGlyph(color: AppColors.secondary, level: 0.85, emoji: '🐻', width: 110, showPercent: true),
              Positioned(
                right: -6,
                top: 0,
                child: Text('💗', style: TextStyle(fontSize: 16.sp)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const _MiniStatusPill(),
        ],
      ),
    );
  }
}

/// Frosted mini status bar under the hero battery: rainbow battery · wifi · pet
/// (matches target_app/10_customize_tab). Drawn at fixed logical size; the parent FittedBox scales it.
class _MiniStatusPill extends StatelessWidget {
  const _MiniStatusPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 5, 8, 5),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: AppColors.white, width: 1.5),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _RainbowBattery(),
          const SizedBox(width: 8),
          const Icon(Icons.wifi_rounded, size: 22, color: AppColors.secondary),
          const SizedBox(width: 6),
          Text('🐻', style: const TextStyle(fontSize: 22, height: 1.1)),
        ],
      ),
    );
  }
}

class _RainbowBattery extends StatelessWidget {
  const _RainbowBattery();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 20,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.lilacStrong, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < AppColors.rainbow.length; i++)
                Container(
                  width: 6,
                  margin: EdgeInsets.only(left: i == 0 ? 0 : 1.5),
                  decoration: BoxDecoration(color: AppColors.rainbow[i], borderRadius: BorderRadius.circular(2)),
                ),
            ],
          ),
        ),
        Container(
          width: 3,
          height: 8,
          decoration: const BoxDecoration(
            color: AppColors.lilacStrong,
            borderRadius: BorderRadius.horizontal(right: Radius.circular(2)),
          ),
        ),
      ],
    );
  }
}

class _NotchIconFallback extends StatelessWidget {
  const _NotchIconFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44.r,
      height: 44.r,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.lilacStrong, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadii.sm.r),
      ),
      child: Icon(Icons.smartphone_rounded, color: AppColors.white, size: 28.r),
    );
  }
}

/// Small illustrated card in the right bento column (Notch / Stickers).
class _SmallFeatureCard extends StatelessWidget {
  const _SmallFeatureCard({
    required this.title,
    required this.subtitle,
    required this.image,
    required this.fallback,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String image;
  final Widget fallback;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _ArtCard(
    onTap: onTap,
    image: image,
    fallback: DecoratedBox(
      decoration: const BoxDecoration(gradient: AppGradients.sky),
      child: Padding(
        padding: EdgeInsets.only(bottom: 34.h),
        child: Center(child: fallback),
      ),
    ),
    title: title,
    subtitle: subtitle,
  );
}

/// Wide Animation card: art fills the card (pets on the right); title + subtitle sit straight on the calm
/// sky at the left over a soft white fade, so there is no empty gap and the copy stays readable.
class _BannerCard extends StatelessWidget {
  const _BannerCard({
    required this.onTap,
    required this.image,
    required this.fallback,
    required this.title,
    required this.subtitle,
  });

  final VoidCallback onTap;
  final String image;
  final Widget fallback;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadii.lg.r);
    return TapEffect(
      onTap: onTap,
      scale: 0.97,
      child: Container(
        decoration: BoxDecoration(borderRadius: radius, boxShadow: AppShadows.soft),
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: AppColors.white, width: 2),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AppImage(image, fit: BoxFit.cover, alignment: Alignment.centerRight, fallback: fallback),
              // Left fade behind the copy.
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    stops: const [0, 0.38, 0.62],
                    colors: [
                      AppColors.white.withValues(alpha: 0.9),
                      AppColors.white.withValues(alpha: 0.62),
                      AppColors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(14.w, 14.h, 0, 14.h),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: FractionallySizedBox(
                    widthFactor: 0.36,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.title(fontSize: 17),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          subtitle,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.body(fontSize: 11, color: AppColors.textPrimary),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Wide purple→pink Battery Troll card.
class _TrollCard extends StatelessWidget {
  const _TrollCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TapEffect(
      onTap: onTap,
      scale: 0.97,
      child: Container(
        height: 132.h,
        padding: EdgeInsets.fromLTRB(18.w, 14.h, 12.w, 14.h),
        decoration: BoxDecoration(
          gradient: AppGradients.brand,
          borderRadius: BorderRadius.circular(AppRadii.lg.r),
          boxShadow: AppShadows.glow,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(CustomizeStrings.trollTitle, style: AppTextStyles.title(color: AppColors.white)),
                  Text(CustomizeStrings.trollSubtitle, style: AppTextStyles.body(color: AppColors.white, fontSize: 13)),
                  SizedBox(height: 10.h),
                  _WhitePill(title: CustomizeStrings.trollMode),
                ],
              ),
            ),
            SizedBox(
              width: 120.w,
              child: AppImage(
                AppIcons.cardTroll,
                fallback: FittedBox(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const BatteryGlyph(color: AppColors.gold, level: 1, emoji: '😱', width: 110),
                      Positioned(
                        right: 0,
                        bottom: 4,
                        left: 0,
                        child: Center(
                          child: Text('150%', style: AppTextStyles.subtitle(color: AppColors.secondary, fontSize: 16)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small gradient "Customize Now ›" pill used inside illustrated cards.
class _GradientPill extends StatelessWidget {
  const _GradientPill({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 7.h),
      decoration: BoxDecoration(
        gradient: AppGradients.brand,
        borderRadius: BorderRadius.circular(AppRadii.pill.r),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title, style: AppTextStyles.button(color: AppColors.white, fontSize: 13)),
          Icon(Icons.chevron_right_rounded, color: AppColors.white, size: 18.r),
        ],
      ),
    );
  }
}

/// White pill with pink text + chevron ("Customize Now ›", "Troll mode ›").
class _WhitePill extends StatelessWidget {
  const _WhitePill({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadii.pill.r),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(title, maxLines: 1, style: AppTextStyles.button(color: AppColors.secondary, fontSize: 14)),
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.secondary, size: 20.r),
        ],
      ),
    );
  }
}
