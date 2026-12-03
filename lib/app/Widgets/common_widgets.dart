import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'custom_btn.dart';

/// Scaffold with the pastel pink→lavender page gradient. Use for every screen.
class GradientScaffold extends StatelessWidget {
  const GradientScaffold({
    super.key,
    required this.body,
    this.bottomNavigationBar,
    this.safeTop = true,
    this.safeBottom = true,
  });

  final Widget body;
  final Widget? bottomNavigationBar;
  final bool safeTop;
  final bool safeBottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgTop,
      // The bar sits below the gradient body: paint it with the gradient's END colour so a pinned ad (Search,
      // Favorites) has the same background as the bottom of the screen, not the Scaffold's pink top colour.
      bottomNavigationBar: bottomNavigationBar == null
          ? null
          : ColoredBox(color: AppColors.bgBottom, child: bottomNavigationBar),
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppGradients.page),
        child: SafeArea(top: safeTop, bottom: safeBottom, child: body),
      ),
    );
  }
}

/// White rounded card with lilac border.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.color = AppColors.surface,
    this.gradient,
    this.borderColor = AppColors.lilac,
    this.radius = AppRadii.md,
    this.shadow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color color;
  final Gradient? gradient;
  final Color? borderColor;
  final double radius;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: gradient == null ? color : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius.r),
        border: borderColor == null ? null : Border.all(color: borderColor!, width: 1.5),
        boxShadow: shadow ? AppShadows.soft : null,
      ),
      child: child,
    );
  }
}

/// Section title row: "🔥 Trending ........ [View More ›]".
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.onViewMore});
  final String title;
  final VoidCallback? onViewMore;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: AppTextStyles.title())),
        if (onViewMore != null) ViewMorePill(onPressed: onViewMore),
      ],
    );
  }
}

/// Small gradient bar + label (editor sliders: "▍Height").
class BarLabel extends StatelessWidget {
  const BarLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4.w,
          height: 16.h,
          decoration: BoxDecoration(gradient: AppGradients.brand, borderRadius: BorderRadius.circular(2.r)),
        ),
        SizedBox(width: 8.w),
        Text(text, style: AppTextStyles.subtitle()),
      ],
    );
  }
}

/// Labeled slider with trailing value ("36dp").
class LabeledSlider extends StatelessWidget {
  const LabeledSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.unit = 'dp',
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BarLabel(label),
        Row(
          children: [
            Expanded(
              child: Slider(value: value.clamp(min, max), min: min, max: max, onChanged: onChanged),
            ),
            SizedBox(
              width: 48.w,
              child: Text(
                '${value.round()}$unit',
                textAlign: TextAlign.end,
                style: AppTextStyles.subtitle(fontSize: 14),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Row of colour swatches with a selected ring (theme/icon/percent colour pickers).
class ColorSwatchRow extends StatelessWidget {
  const ColorSwatchRow({super.key, required this.colors, required this.selected, required this.onSelect});

  final List<Color> colors;
  final Color? selected;
  final ValueChanged<Color> onSelect;

  static const defaults = [
    Color(0xFF1A1A2E),
    Color(0xFFFFFFFF),
    Color(0xFFFF3D9A),
    Color(0xFFB13BFF),
    Color(0xFF3D7BFF),
    Color(0xFF34C77B),
    Color(0xFFFF8A3D),
    Color(0xFFFFD33D),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10.w,
      runSpacing: 10.h,
      children: [
        for (final c in colors)
          GestureDetector(
            onTap: () => onSelect(c),
            child: AnimatedContainer(
              duration: AppMotion.fast,
              width: 32.r,
              height: 32.r,
              padding: EdgeInsets.all(3.r),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected?.toARGB32() == c.toARGB32() ? AppColors.primary : AppColors.lilac,
                  width: selected?.toARGB32() == c.toARGB32() ? 2.5 : 1,
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(color: c, shape: BoxShape.circle),
              ),
            ),
          ),
      ],
    );
  }
}
