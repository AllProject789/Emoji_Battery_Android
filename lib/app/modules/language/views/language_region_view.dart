import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../Widgets/simple_screen_header.dart';
import '../../../Widgets/tap_effect.dart';
import '../../../data/ad_keys.dart';
import '../../../data/language_strings.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/language_region_controller.dart';
import 'language_view.dart';

class LanguageRegionView extends GetView<LanguageRegionController> {
  const LanguageRegionView({super.key});

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      body: Column(
        children: [
          SimpleScreenHeader(
            title: LanguageStrings.english,
            trailing: Obx(
              () => controller.selected.value == null
                  ? const SizedBox.shrink()
                  : TapEffect(
                      onTap: controller.next,
                      child: SizedBox(
                        width: 40.r,
                        height: 40.r,
                        child: ShaderMask(
                          blendMode: BlendMode.srcIn,
                          shaderCallback: (bounds) => AppGradients.brand.createShader(bounds),
                          child: Icon(Icons.check_rounded, size: 32.r, color: AppColors.white),
                        ),
                      ),
                    ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(bottom: 16.h),
            child: Text(LanguageStrings.chooseRegion, style: AppTextStyles.body()),
          ),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.fromLTRB(18.w, 0, 18.w, 16.h),
              itemCount: controller.regions.length,
              separatorBuilder: (_, _) => SizedBox(height: 10.h),
              itemBuilder: (_, index) {
                final region = controller.regions[index];
                return Obx(() {
                  final selected = controller.selected.value == region.code;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      TapEffect(
                        onTap: () => controller.select(region.code),
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
                          decoration: BoxDecoration(
                            color: selected ? AppColors.surfaceTint : AppColors.surface,
                            borderRadius: BorderRadius.circular(AppRadii.md.r),
                            border: Border.all(color: selected ? AppColors.secondary : AppColors.lilac),
                          ),
                          child: Row(
                            children: [
                              Text(region.flag, style: AppTextStyles.title(fontSize: 24)),
                              SizedBox(width: 14.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(region.label, style: AppTextStyles.subtitle()),
                                    SizedBox(height: 4.h),
                                    Text(region.country, style: AppTextStyles.body()),
                                  ],
                                ),
                              ),
                              if (selected) Icon(Icons.check_circle_rounded, color: AppColors.secondary, size: 22.r),
                            ],
                          ),
                        ),
                      ),
                      if (index == 0 && controller.showHint.value)
                        Positioned(right: 52.w, top: 24.h, child: const LanguageTapHand()),
                    ],
                  );
                });
              },
            ),
          ),
          Obx(
            () => NativeAdCard(
              placement: controller.selected.value == null
                  ? AdKey.nativeLanguageEnglish
                  : AdKey.nativeLanguageEnglishPicked,
              margin: EdgeInsets.fromLTRB(12.w, 0, 12.w, 8.h),
              instantSwap: true,
              cacheNextOnLeave: false,
            ),
          ),
        ],
      ),
    );
  }
}
