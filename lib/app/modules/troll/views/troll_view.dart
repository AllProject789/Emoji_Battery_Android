import '../../../Widgets/grid_with_ad.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../data/ad_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/preview_apply_screen.dart';
import '../../../Widgets/item_card.dart';
import '../../../Widgets/status_bar_preview.dart';
import '../../../Widgets/tap_effect.dart';
import '../../../data/customize_strings.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/troll_controller.dart';

/// Battery Troll: preview, fake % slider (0–150) + quick chips, template grid, sticky Apply.
class TrollView extends GetView<TrollController> {
  const TrollView({super.key});

  @override
  Widget build(BuildContext context) {
    return PreviewApplyScreen(
      title: CustomizeStrings.trollHeader,
      preview: Obx(() => StatusBarPreview(config: controller.draft.value)),
      previewGap: 14,
      showScrollHint: true,
      onApply: controller.apply,
      belowApply: Obx(() {
        if (!controller.isApplied.value) return const SizedBox.shrink();
        return TextButton(
          onPressed: controller.turnOff,
          child: Text(
            CustomizeStrings.turnOffTroll,
            style: AppTextStyles.subtitle(color: AppColors.primary, fontSize: 14),
          ),
        );
      }),
      children: [
        _PercentCard(controller: controller),
        SizedBox(height: 18.h),
        BarLabel(CustomizeStrings.templates),
        SizedBox(height: 10.h),
        Obx(() {
          final selected = controller.selectedId;
          // Home-layout native after the first 3 templates.
          return GridWithAd(
            itemCount: controller.templates.length,
            ad: NativeAdCard(
              placement: AdKey.nativeTroll,
              height: 190,
              margin: EdgeInsets.only(top: 12.h, bottom: 2.h),
            ),
            itemBuilder: (_, i) {
              final item = controller.templates[i];
              return ItemCard(item: item, selected: item.id == selected, onTap: () => controller.selectTemplate(item))
                  .animate(delay: AppMotion.stagger * i)
                  .fadeIn(duration: AppMotion.medium)
                  .scale(begin: const Offset(0.9, 0.9), curve: Curves.easeOutBack);
            },
          );
        }),
      ],
    );
  }
}

class _PercentCard extends StatelessWidget {
  const _PercentCard({required this.controller});
  final TrollController controller;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 14.h),
      child: Obx(() {
        final p = controller.percent;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: BarLabel(CustomizeStrings.fakeLevel)),
                AnimatedSwitcher(
                  duration: AppMotion.fast,
                  transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                  child: ShaderMask(
                    key: ValueKey(p),
                    shaderCallback: AppGradients.brand.createShader,
                    child: Text('$p%', style: AppTextStyles.heading(color: AppColors.white, fontSize: 36)),
                  ),
                ),
              ],
            ),
            Text(CustomizeStrings.fakeLevelHint, style: AppTextStyles.body(fontSize: 12)),
            Slider(value: p.toDouble(), min: 0, max: 150, divisions: 150, onChanged: controller.setPercent),
            Row(
              children: [
                for (final v in CustomizeStrings.trollQuickValues)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4.w),
                      child: _QuickChip(
                        label: '$v%',
                        selected: p == v,
                        onTap: () => controller.setPercent(v.toDouble()),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      }),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TapEffect(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        height: 34.h,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: selected ? AppGradients.brand : null,
          color: selected ? null : AppColors.surfaceTint,
          borderRadius: BorderRadius.circular(AppRadii.pill.r),
          border: selected ? null : Border.all(color: AppColors.lilac),
        ),
        child: Text(
          label,
          style: AppTextStyles.subtitle(fontSize: 14, color: selected ? AppColors.white : AppColors.textPrimary),
        ),
      ),
    );
  }
}
