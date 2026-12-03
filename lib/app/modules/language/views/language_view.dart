import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/app_image.dart';
import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../Widgets/tap_effect.dart';
import '../../../data/ad_keys.dart';
import '../../../data/language_strings.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/language_controller.dart';
import '../../../data/services/tap_analytics.dart';

/// 03_language: "Select language" + ✓, rounded rows with flag, native ad bottom.
class LanguageView extends GetView<LanguageController> {
  const LanguageView({super.key});

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      body: Column(
        children: [
          _Header(controller: controller),
          Expanded(
            child: ListView.separated(
              // No top padding: the header's own bottom padding is the only space above English.
              padding: EdgeInsets.fromLTRB(18.w, 0, 18.w, 16.h),
              physics: const BouncingScrollPhysics(),
              itemCount: controller.languages.length,
              separatorBuilder: (_, _) => SizedBox(height: 10.h),
              itemBuilder: (_, i) {
                final lang = controller.languages[i];
                final row = Obx(
                  () => Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _LanguageRow(
                        option: lang,
                        selected: controller.selected.value == lang.code,
                        onTap: () => controller.select(lang.code),
                      ),
                      // First run: hint to tap English until a language is chosen.
                      if (lang.code == 'en' && controller.showHint.value)
                        Positioned(right: 52.w, top: 24.h, child: const LanguageTapHand()),
                    ],
                  ),
                );
                if (!controller.shouldAnimateRow(lang.code)) return row;
                return row
                    .animate()
                    .fadeIn(delay: AppMotion.stagger * i.clamp(0, 10), duration: AppMotion.medium)
                    .slideY(begin: 0.2, curve: Curves.easeOutCubic);
              },
            ),
          ),
          Obx(
            () => NativeAdCard(
              margin: EdgeInsets.fromLTRB(12.w, 0, 12.w, 8.h),
              placement: controller.picked.value ? AdKey.nativeLanguagePicked : AdKey.nativeLanguage,
              instantSwap: true,
              cacheNextOnLeave: false,
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.controller});
  final LanguageController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 10.h, 12.w, 8.h),
      child: Row(
        children: [
          // Back arrow only when opened from Settings (first run has nowhere to go back to).
          SizedBox(
            width: 40.r,
            height: 40.r,
            child: controller.fromSettings
                ? IconButton(
                    onPressed: Get.back,
                    padding: EdgeInsets.zero,
                    icon: TrackTap(
                      'back',
                      child: Icon(Icons.arrow_back_ios_new_rounded, size: 22.r, color: AppColors.textPrimary),
                    ),
                  )
                : null,
          ),
          Expanded(
            child: Text(LanguageStrings.title, textAlign: TextAlign.center, style: AppTextStyles.title()),
          ),
          Obx(() {
            final enabled = controller.selected.value != null;
            if (!enabled) return SizedBox(width: 40.r, height: 40.r);
            return _confirmButton(enabled);
          }),
        ],
      ),
    );
  }

  Widget _confirmButton(bool enabled) {
    return TapEffect(
      onTap: enabled ? controller.confirm : null,
      child: AnimatedOpacity(
        duration: AppMotion.medium,
        opacity: enabled ? 1 : 0.35,
        child: SizedBox(
          width: 40.r,
          height: 40.r,
          child: ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (r) => AppGradients.brand.createShader(r),
            child: Icon(Icons.check_rounded, size: 32.r, color: AppColors.white),
          ),
        ),
      ),
    );
  }
}

/// Tapping-hand hint (ChatGPT art when present, 👆 fallback); never intercepts touches.
class LanguageTapHand extends StatelessWidget {
  const LanguageTapHand({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child:
          SizedBox(
                width: 28.r,
                height: 28.r,
                child: AppImage(
                  AppIcons.howToHand,
                  fallback: Align(
                    alignment: Alignment.topLeft,
                    child: Transform.rotate(
                      angle: -0.5,
                      child: Text('👆', style: TextStyle(fontSize: 20.sp)),
                    ),
                  ),
                ),
              )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .move(begin: Offset.zero, end: Offset(-5.r, -5.r), duration: 550.ms, curve: Curves.easeInOut),
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({required this.option, required this.selected, required this.onTap});

  final LanguageOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TapEffect(
      onTap: onTap,
      scale: 0.97,
      child: AnimatedContainer(
        duration: AppMotion.medium,
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: selected ? AppColors.surfaceTint : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.md.r),
          border: Border.all(color: selected ? AppColors.secondary : AppColors.lilac, width: selected ? 1.8 : 1.2),
          boxShadow: selected ? AppShadows.glow.map((s) => s.scale(0.5)).toList() : AppShadows.soft,
        ),
        child: Row(
          children: [
            Container(
              width: 40.r,
              height: 40.r,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: AppColors.surfaceTint, shape: BoxShape.circle),
              child: Text(option.flag, style: AppTextStyles.title(fontSize: 22)),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Text(option.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.subtitle()),
            ),
            _Radio(selected: selected),
          ],
        ),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppMotion.medium,
      width: 24.r,
      height: 24.r,
      padding: EdgeInsets.all(3.r),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: selected ? AppColors.secondary : AppColors.textSecondary, width: 1.6),
      ),
      child: AnimatedScale(
        scale: selected ? 1 : 0,
        duration: AppMotion.medium,
        curve: Curves.easeOutBack,
        child: const DecoratedBox(
          decoration: BoxDecoration(gradient: AppGradients.brand, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
