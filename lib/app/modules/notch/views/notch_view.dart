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
import '../../../data/customize_strings.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/notch_controller.dart';

/// Notch: status bar preview, Enable switch, notch style grid, sticky Apply.
class NotchView extends GetView<NotchController> {
  const NotchView({super.key});

  @override
  Widget build(BuildContext context) {
    return PreviewApplyScreen(
      title: CustomizeStrings.notchHeader,
      preview: Obx(() => StatusBarPreview(config: controller.draft.value)),
      previewGap: 6,
      onApply: controller.apply,
      bottomAd: const BannerAdCard(placement: AdKey.bannerNotch),
      children: [
        Text(CustomizeStrings.notchHint, textAlign: TextAlign.center, style: AppTextStyles.body(fontSize: 12)),
        SizedBox(height: 12.h),
        AppCard(
          padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 14.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: BarLabel(CustomizeStrings.enableNotch)),
                  Obx(() => Switch(value: controller.enabled, onChanged: controller.setEnabled)),
                ],
              ),
              SizedBox(height: 8.h),
              BarLabel(CustomizeStrings.notchStyle),
              SizedBox(height: 10.h),
              Obx(() {
                final selected = controller.selectedId;
                final enabled = controller.enabled;
                return AnimatedOpacity(
                  duration: AppMotion.medium,
                  opacity: enabled ? 1 : 0.5,
                  // Same Home-layout native after the first 3 styles.
                  child: GridWithAd(
                    itemCount: controller.notches.length,
                    ad: NativeAdCard(
                      placement: AdKey.nativeNotch,
                      height: 190,
                      margin: EdgeInsets.only(top: 12.h, bottom: 2.h),
                    ),
                    itemBuilder: (_, i) {
                      final item = controller.notches[i];
                      return ItemCard(
                            item: item,
                            selected: enabled && item.id == selected,
                            onTap: () => controller.select(item),
                          )
                          .animate(delay: AppMotion.stagger * i)
                          .fadeIn(duration: AppMotion.medium)
                          .scale(begin: const Offset(0.9, 0.9), curve: Curves.easeOutBack);
                    },
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}
