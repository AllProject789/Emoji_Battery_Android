import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/app_image.dart';
import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/custom_btn.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../data/ad_keys.dart';
import '../../../Widgets/tap_effect.dart';
import '../../../data/island_strings.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/island_controller.dart';

/// Light barrier so the island stage above the sheet stays visible while editing.
Future<void> _sheet(List<Widget> children) => Get.bottomSheet(
  SafeArea(
    top: false,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxHeight: Get.height * 0.9),
      child: Container(
        padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 14.h),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg.r)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 44.w,
                        height: 5.h,
                        decoration: BoxDecoration(color: AppColors.lilac, borderRadius: BorderRadius.circular(3)),
                      ),
                    ),
                    SizedBox(height: 14.h),
                    ...children,
                  ],
                ),
              ),
            ),
            SizedBox(height: 14.h),
            AppGradientButton(title: IslandStrings.done, onPressed: Get.back),
            NativeAdCard(
              margin: EdgeInsets.only(top: 12.h),
              placement: AdKey.nativeIslandSheet,
              height: 190,
            ),
          ],
        ),
      ),
    ),
  ),
  isScrollControlled: true,
  barrierColor: Colors.black.withValues(alpha: 0.12),
);

Widget _switchRow(String title, {String? subtitle, required bool value, required ValueChanged<bool> onChanged}) =>
    Container(
      padding: EdgeInsets.fromLTRB(14.w, 6.h, 8.w, 6.h),
      decoration: BoxDecoration(color: AppColors.surfaceTint, borderRadius: BorderRadius.circular(AppRadii.md.r)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.subtitle(fontSize: 15)),
                if (subtitle != null) Text(subtitle, style: AppTextStyles.caption(color: AppColors.textSecondary)),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );

// ── Setting ───────────────────────────────────────────────────────────────
Future<void> showIslandSettingSheet(IslandController c) => _sheet([
  Text(IslandStrings.dynamicStyle, style: AppTextStyles.title(fontSize: 16)),
  SizedBox(height: 10.h),
  Obx(() => _switchRow(IslandStrings.showPendant, value: c.c.islandShowPendant, onChanged: c.setShowPendant)),
  SizedBox(height: 14.h),
  _SidePicker(controller: c, left: true),
  SizedBox(height: 12.h),
  _SidePicker(controller: c, left: false),
]);

class _SidePicker extends StatelessWidget {
  const _SidePicker({required this.controller, required this.left});
  final IslandController controller;
  final bool left;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final id = left ? controller.c.islandLeftId : controller.c.islandRightId;
      final side = controller.sideOf(id);
      Widget option(IslandSide s, IconData icon, String label) {
        final on = side == s;
        return Expanded(
          child: TapEffect(
            onTap: () => controller.setSide(left: left, side: s),
            child: AnimatedContainer(
              duration: AppMotion.fast,
              height: 40.h,
              decoration: BoxDecoration(
                color: on ? AppColors.white : AppColors.surfaceTint,
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(color: on ? AppColors.primary : Colors.transparent, width: 1.5),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 18.r, color: on ? AppColors.primary : AppColors.textSecondary),
                  SizedBox(width: 4.w),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.subtitle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            left ? IslandStrings.leftSide : IslandStrings.rightSide,
            style: AppTextStyles.subtitle(fontSize: 15, color: AppColors.primary),
          ),
          SizedBox(height: 8.h),
          Row(
            children: [
              option(IslandSide.none, Icons.block_rounded, IslandStrings.none),
              SizedBox(width: 8.w),
              option(IslandSide.pendant, Icons.pets_rounded, IslandStrings.usePendant),
              SizedBox(width: 8.w),
              option(IslandSide.emoji, Icons.emoji_emotions_rounded, IslandStrings.emoji),
            ],
          ),
          if (side == IslandSide.emoji) ...[
            SizedBox(height: 8.h),
            SizedBox(
              height: 46.r,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: controller.sideEmojis.length,
                separatorBuilder: (_, _) => SizedBox(width: 8.w),
                itemBuilder: (_, i) {
                  final item = controller.sideEmojis[i];
                  final on = item.id == id;
                  return TapEffect(
                    onTap: () => controller.setSideEmoji(left: left, item: item),
                    child: Container(
                      width: 46.r,
                      padding: EdgeInsets.all(5.r),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceTint,
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(color: on ? AppColors.primary : Colors.transparent, width: 1.5),
                      ),
                      child: ItemThumb(item),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      );
    });
  }
}

// ── Island types ──────────────────────────────────────────────────────────
Future<void> showIslandTypesSheet(IslandController c) => _sheet([
  Center(child: Text(IslandStrings.islandHint, style: AppTextStyles.subtitle(fontSize: 15))),
  SizedBox(height: 14.h),
  Obx(
    () => _switchRow(
      IslandStrings.animatedIsland,
      subtitle: IslandStrings.animatedIslandSub,
      value: c.c.islandResident,
      onChanged: c.setResident,
    ),
  ),
  SizedBox(height: 10.h),
  Obx(
    () => _switchRow(
      IslandStrings.chargingIsland,
      subtitle: IslandStrings.chargingIslandSub,
      value: c.c.islandCharging,
      onChanged: (v) {
        c.setCharging(v);
        if (v != c.previewCharging.value) c.togglePreviewCharging();
      },
    ),
  ),
  SizedBox(height: 12.h),
  Text(
    IslandStrings.moreIslands,
    textAlign: TextAlign.center,
    style: AppTextStyles.caption(color: AppColors.textSecondary),
  ),
]).then((_) => c.previewCharging.value = false);

// ── Position ──────────────────────────────────────────────────────────────
Future<void> showIslandPositionSheet(IslandController c) => _sheet([
  Obx(
    () => LabeledSlider(
      label: IslandStrings.moveLeftRight,
      value: c.c.islandOffsetX,
      min: IslandController.minOffsetX,
      max: IslandController.maxOffsetX,
      onChanged: c.setOffsetX,
    ),
  ),
  Obx(
    () => LabeledSlider(
      label: IslandStrings.moveUpDown,
      value: c.c.islandOffsetY,
      min: IslandController.minOffsetY,
      max: IslandController.maxOffsetY,
      onChanged: c.setOffsetY,
    ),
  ),
  Obx(
    () => LabeledSlider(
      label: IslandStrings.size,
      value: c.c.islandScale * 100,
      min: IslandController.minScale * 100,
      max: IslandController.maxScale * 100,
      unit: '%',
      onChanged: (v) => c.setScale(v / 100),
    ),
  ),
  SizedBox(height: 6.h),
  Center(
    child: TextButton(
      onPressed: c.resetPosition,
      child: Text(
        IslandStrings.reset,
        style: AppTextStyles.subtitle(
          fontSize: 14,
          color: AppColors.primary,
        ).copyWith(decoration: TextDecoration.underline, decorationColor: AppColors.primary),
      ),
    ),
  ),
]);
