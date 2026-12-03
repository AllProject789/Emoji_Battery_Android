import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../Widgets/app_image.dart';
import '../../Widgets/custom_btn.dart';
import '../../data/app_strings.dart';
import '../../data/review_strings.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_text_styles.dart';
import '../../data/services/tap_analytics.dart';

Future<bool> showRateDialog() async {
  final rate = await Get.dialog<bool>(
    const RateDialog(),
    barrierColor: AppColors.black.withValues(alpha: 0.35),
    transitionDuration: AppMotion.fast,
    transitionCurve: Curves.easeOut,
  );
  return rate ?? false;
}

/// Star Hug invitation; native Google Play collects the actual rating.
class RateDialog extends StatelessWidget {
  const RateDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.white.withValues(alpha: 0),
      surfaceTintColor: AppColors.white.withValues(alpha: 0),
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 360.w),
        child: LayoutBuilder(
          builder: (_, constraints) => SingleChildScrollView(
            child: Stack(
              key: const ValueKey('rate-dialog-content'),
              children: [
                Positioned(
                  top: 40.w,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(30.r),
                      boxShadow: AppShadows.soft,
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(
                      child: AppImage(
                        AppIcons.reviewStarHug,
                        width: constraints.maxWidth,
                        height: 240.w,
                        fit: BoxFit.contain,
                        fallback: Padding(
                          padding: EdgeInsets.all(32.r),
                          child: AppImage(
                            AppIcons.appIcon,
                            fallback: Icon(Icons.star_rounded, size: 96.r, color: AppColors.gold),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(24.w, 4.h, 24.w, 12.h),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            ReviewStrings.title,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.title(fontSize: 26),
                          ),
                          SizedBox(height: 12.h),
                          Text(
                            ReviewStrings.message,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.body(fontSize: 15).copyWith(fontWeight: FontWeight.w600),
                          ),
                          SizedBox(height: 22.h),
                          AppGradientButton(
                            title: ReviewStrings.rateNow,
                            height: 48,
                            fontSize: 20,
                            onPressed: () => Get.back(result: true),
                          ),
                          SizedBox(height: 6.h),
                          TextButton(
                            onPressed: () => Get.back(result: false),
                            child: Text(
                              ReviewStrings.notNow,
                              style: AppTextStyles.subtitle(color: AppColors.textSecondary, fontSize: 16),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                // Inside the Stack bounds so this stays tappable above the art.
                Positioned(
                  top: 48.w,
                  right: 4.w,
                  child: IconButton(
                    tooltip: AppStrings.close,
                    icon: TrackTap(
                      'close',
                      child: Icon(Icons.close_rounded, size: 22.r, color: AppColors.textSecondary),
                    ),
                    onPressed: () => Get.back(result: false),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
