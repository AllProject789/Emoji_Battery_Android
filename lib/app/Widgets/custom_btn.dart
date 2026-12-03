import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_text_styles.dart';
import 'scroll_motion.dart';
import 'tap_effect.dart';
import '../data/services/tap_analytics.dart';

/// Purple→pink gradient pill — the main CTA (Apply, Start, Agree, Get it Free).
/// Pass `onPressed: null` for the disabled look.
class AppGradientButton extends StatelessWidget {
  const AppGradientButton({
    super.key,
    required this.title,
    this.onPressed,
    this.leading,
    this.trailing,
    this.height = 52,
    this.expand = true,
    this.fontSize = 18,
    this.fitLabel = false,
  });

  final String title;
  final VoidCallback? onPressed;
  final Widget? leading;
  final Widget? trailing;
  final double height;
  final bool expand;
  final double fontSize;
  final bool fitLabel;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return TapEffect(
      onTap: onPressed,
      child: AnimatedContainer(
        duration: AppMotion.medium,
        height: height.h,
        width: expand ? double.infinity : null,
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        decoration: BoxDecoration(
          gradient: enabled ? AppGradients.brand : AppGradients.brandDisabled,
          borderRadius: BorderRadius.circular(AppRadii.pill.r),
          boxShadow: enabled ? AppShadows.glow : null,
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (leading != null) ...[leading!, SizedBox(width: 8.w)],
            if (fitLabel)
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(title, style: AppTextStyles.button(fontSize: fontSize)),
                ),
              )
            else
              Text(title, style: AppTextStyles.button(fontSize: fontSize)),
            if (trailing != null) ...[SizedBox(width: 8.w), trailing!],
          ],
        ),
      ),
    );
  }
}

/// White pill with purple outline — secondary CTA (Close, Get All Styles).
class AppOutlinedButton extends StatelessWidget {
  const AppOutlinedButton({
    super.key,
    required this.title,
    this.onPressed,
    this.trailing,
    this.height = 52,
    this.fitLabel = false,
  });

  final String title;
  final VoidCallback? onPressed;
  final Widget? trailing;
  final double height;
  final bool fitLabel;

  @override
  Widget build(BuildContext context) {
    return TapEffect(
      onTap: onPressed,
      child: Container(
        height: height.h,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(AppRadii.pill.r),
          border: Border.all(color: AppColors.primary, width: 2.w),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (fitLabel)
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(title, style: AppTextStyles.button(color: AppColors.primary)),
                ),
              )
            else
              Text(title, style: AppTextStyles.button(color: AppColors.primary)),
            if (trailing != null) ...[SizedBox(width: 8.w), trailing!],
          ],
        ),
      ),
    );
  }
}

/// Small gradient pill (e.g. "Start" on the Enable card).
class SmallGradientPill extends StatelessWidget {
  const SmallGradientPill({super.key, required this.title, this.onPressed});
  final String title;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TapEffect(
      onTap: onPressed,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 6.h),
        decoration: BoxDecoration(
          gradient: AppGradients.brand,
          borderRadius: BorderRadius.circular(AppRadii.pill.r),
          boxShadow: AppShadows.glow,
        ),
        child: Text(title, style: AppTextStyles.button(fontSize: 16)),
      ),
    );
  }
}

/// Round lilac icon button (header: search, crown, heart).
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.iconWidget,
    this.color = AppColors.primary,
    this.background = AppColors.surfaceTint,
    this.size = 40,
    this.track,
  });

  /// Analytics label for this icon-only button (e.g. 'search').
  final String? track;
  final IconData icon;
  final Widget? iconWidget;
  final VoidCallback? onPressed;
  final Color color;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) {
    return TapEffect(
      onTap: onPressed,
      child: TrackTap(
        track ?? 'icon',
        child: Container(
          width: size.r,
          height: size.r,
          decoration: BoxDecoration(color: background, shape: BoxShape.circle),
          child: iconWidget == null
              ? Icon(icon, color: color, size: (size * 0.55).r)
              : Center(
                  child: SizedBox(width: (size * 0.6).r, height: (size * 0.6).r, child: iconWidget),
                ),
        ),
      ),
    );
  }
}

/// "View More ›" pill used in section headers.
class ViewMorePill extends StatelessWidget {
  const ViewMorePill({super.key, this.onPressed, this.title = 'View More'});
  final VoidCallback? onPressed;
  final String title;

  @override
  Widget build(BuildContext context) {
    return TapEffect(
      onTap: onPressed,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(AppRadii.pill.r),
          border: Border.all(color: AppColors.lilacStrong),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title.tr, style: AppTextStyles.subtitle(fontSize: 13)),
            SizedBox(width: 2.w),
            const _ViewMoreArrow(),
          ],
        ),
      ),
    );
  }
}

/// Looping animated chevrons (assets/lottie/view_more.json), tinted to the text colour.
class _ViewMoreArrow extends StatelessWidget {
  const _ViewMoreArrow();

  static final _delegates = LottieDelegates(
    values: [
      ValueDelegate.color(const ['**'], value: AppColors.textPrimary),
    ],
  );

  @override
  Widget build(BuildContext context) {
    // Muted (not rebuilt) while a tab scrolls: every row has one of these, all ticking every frame otherwise.
    // TickerMode only toggles the ticker, so the Lottie widget is never rebuilt at scroll start/end.
    return ValueListenableBuilder<bool>(
      valueListenable: ScrollMotion.active,
      child: Lottie.asset(
        AppIcons.viewMoreLottie,
        width: 20.r,
        height: 20.r,
        delegates: _delegates,
        errorBuilder: (_, _, _) => Icon(Icons.chevron_right_rounded, size: 18.r, color: AppColors.textPrimary),
      ),
      builder: (_, scrolling, child) => TickerMode(enabled: !scrolling, child: child!),
    );
  }
}
