import '../../../../data/ad_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../../Widgets/native_ad_card.dart';
import '../../../../Widgets/tap_effect.dart';
import '../../../../data/sticker_strings.dart';
import '../../../../model/status_bar_config.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_text_styles.dart';
import '../../controllers/sticker_controller.dart';

/// "Adjustment" bottom sheet for the selected sticker: Size, Rotate, D-pad position.
/// Light barrier so the sticker stays visible while it moves.
Future<void> showStickerAdjustSheet() => Get.bottomSheet<void>(
  const _AdjustSheet(),
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  barrierColor: Colors.black12,
  enterBottomSheetDuration: AppMotion.medium,
  exitBottomSheetDuration: AppMotion.fast,
);

class _AdjustSheet extends GetView<StickerController> {
  const _AdjustSheet();

  static const _stepX = 0.02;
  static const _stepY = 8.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg.r)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 12.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44.w,
                  height: 5.h,
                  decoration: BoxDecoration(color: AppColors.lilac, borderRadius: BorderRadius.circular(3.r)),
                ),
              ),
              SizedBox(height: 16.h),
              Text(StickerStrings.adjustment, textAlign: TextAlign.center, style: AppTextStyles.title(fontSize: 22)),
              SizedBox(height: 14.h),
              Obx(() {
                final st = controller.selectedSticker;
                if (st == null) return const SizedBox.shrink();
                return Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(StickerStrings.size, style: AppTextStyles.subtitle(fontSize: 15)),
                          Slider(
                            value: st.sizeDp,
                            min: StickerPlacement.minSize,
                            max: StickerPlacement.maxSize,
                            onChanged: controller.setSize,
                          ),
                          Text(StickerStrings.rotate, style: AppTextStyles.subtitle(fontSize: 15)),
                          Slider(value: st.rotation, min: -180, max: 180, onChanged: controller.setRotation),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    _DPad(
                      onUp: () => controller.nudge(0, -_stepY),
                      onDown: () => controller.nudge(0, _stepY),
                      onLeft: () => controller.nudge(-_stepX, 0),
                      onRight: () => controller.nudge(_stepX, 0),
                    ),
                  ],
                );
              }),
              NativeAdCard(
                margin: EdgeInsets.only(top: 12.h),
                placement: AdKey.nativeAdjust,
                height: 150,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 4 gradient circles in a cross (reference D-pad).
class _DPad extends StatelessWidget {
  const _DPad({required this.onUp, required this.onDown, required this.onLeft, required this.onRight});

  final VoidCallback onUp;
  final VoidCallback onDown;
  final VoidCallback onLeft;
  final VoidCallback onRight;

  @override
  Widget build(BuildContext context) {
    Widget b(IconData icon, VoidCallback onTap) => TapEffect(
      onTap: onTap,
      scale: 0.88,
      child: Container(
        width: 44.r,
        height: 44.r,
        decoration: const BoxDecoration(gradient: AppGradients.brand, shape: BoxShape.circle),
        child: Icon(icon, color: AppColors.white, size: 24.r),
      ),
    );
    final gap = SizedBox(width: 44.r, height: 44.r);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(mainAxisSize: MainAxisSize.min, children: [gap, b(Icons.keyboard_arrow_up_rounded, onUp), gap]),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [b(Icons.keyboard_arrow_left_rounded, onLeft), gap, b(Icons.keyboard_arrow_right_rounded, onRight)],
        ),
        Row(mainAxisSize: MainAxisSize.min, children: [gap, b(Icons.keyboard_arrow_down_rounded, onDown), gap]),
      ],
    );
  }
}
