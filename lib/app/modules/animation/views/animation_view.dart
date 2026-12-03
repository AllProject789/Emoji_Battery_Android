import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/app_image.dart';
import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/preview_apply_screen.dart';
import '../../../Widgets/item_card.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../Widgets/status_bar_preview.dart';
import '../../../data/ad_keys.dart';
import '../../../data/customize_strings.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/animation_controller.dart';

/// Animation: bouncing pet preview, Enable switch, size slider, style grid, sticky Apply.
class AnimationFxView extends GetView<AnimationFxController> {
  const AnimationFxView({super.key});

  @override
  Widget build(BuildContext context) {
    return PreviewApplyScreen(
      title: CustomizeStrings.animationHeader,
      preview: const _PreviewCard(),
      previewGap: 14,
      onApply: controller.apply,
      aboveApply: NativeAdCard(
        margin: EdgeInsets.symmetric(horizontal: 16.w),
        placement: AdKey.nativeAnimation,
        height: 88,
      ),
      children: [
        AppCard(
          padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 14.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: BarLabel(CustomizeStrings.enableAnimation)),
                  Obx(() => Switch(value: controller.enabled, onChanged: controller.setEnabled)),
                ],
              ),
              SizedBox(height: 6.h),
              Obx(
                () => LabeledSlider(
                  label: CustomizeStrings.animationSize,
                  value: controller.size,
                  min: AnimationFxController.minSize,
                  max: AnimationFxController.maxSize,
                  onChanged: controller.setSize,
                ),
              ),
              SizedBox(height: 8.h),
              BarLabel(CustomizeStrings.animationStyle),
              SizedBox(height: 10.h),
              Obx(() {
                final selected = controller.selectedId;
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: controller.animations.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 10.h,
                    crossAxisSpacing: 10.w,
                    childAspectRatio: 0.78,
                  ),
                  itemBuilder: (_, i) {
                    final item = controller.animations[i];
                    final isSel = item.id == selected;
                    return Column(
                          children: [
                            AspectRatio(
                              aspectRatio: 1,
                              child: ItemCard(item: item, selected: isSel, onTap: () => controller.select(item)),
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              (item.name ?? '').tr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.caption(color: isSel ? AppColors.primary : AppColors.textSecondary),
                            ),
                          ],
                        )
                        .animate(delay: AppMotion.stagger * i)
                        .fadeIn(duration: AppMotion.medium)
                        .scale(begin: const Offset(0.9, 0.9), curve: Curves.easeOutBack);
                  },
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}

/// White card with the selected pet bouncing, status bar preview underneath.
class _PreviewCard extends GetView<AnimationFxController> {
  const _PreviewCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.all(12.r),
      child: Obx(() {
        final item = controller.selectedItem;
        final enabled = controller.enabled;
        final petSize = (controller.size * 2.2).r;
        return Column(
          children: [
            SizedBox(
              height: 120.h,
              child: Center(
                child: AnimatedOpacity(
                  duration: AppMotion.medium,
                  opacity: enabled ? 1 : 0.35,
                  child: AnimatedSwitcher(
                    duration: AppMotion.medium,
                    transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                    child: AnimatedContainer(
                      key: ValueKey(item.id),
                      duration: AppMotion.fast,
                      width: petSize,
                      height: petSize,
                      child: ItemThumb(item)
                          .animate(onPlay: (c) => c.repeat(reverse: true))
                          .moveY(begin: 0, end: -8, duration: 900.ms, curve: Curves.easeInOut),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 8.h),
            StatusBarPreview(config: controller.draft.value),
          ],
        );
      }),
    );
  }
}
