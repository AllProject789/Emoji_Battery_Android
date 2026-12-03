import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../../Widgets/app_image.dart';
import '../../../../Widgets/custom_btn.dart';
import '../../../../data/editor_strings.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_icons.dart';
import '../../../../theme/app_text_styles.dart';

/// Small themed "Discard changes?" dialog. Returns true to discard.
class DiscardDialog extends StatelessWidget {
  const DiscardDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.white,
      insetPadding: EdgeInsets.symmetric(horizontal: 32.w),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.lg.r)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 22.h, 20.w, 18.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppImage(
              AppIcons.discardIcon,
              width: 96.r,
              height: 96.r,
              fallback: Container(
                width: 56.r,
                height: 56.r,
                decoration: const BoxDecoration(color: AppColors.surfaceTint, shape: BoxShape.circle),
                child: Icon(Icons.edit_note_rounded, size: 32.r, color: AppColors.primary),
              ),
            ),
            SizedBox(height: 8.h),
            Text(EditorStrings.discardTitle, style: AppTextStyles.title()),
            SizedBox(height: 6.h),
            Text(EditorStrings.discardMessage, textAlign: TextAlign.center, style: AppTextStyles.body()),
            SizedBox(height: 18.h),
            AppGradientButton(
              title: EditorStrings.keepEditing,
              height: 46,
              fontSize: 16,
              onPressed: () => Get.back(result: false),
            ),
            SizedBox(height: 10.h),
            AppOutlinedButton(title: EditorStrings.discard, height: 46, onPressed: () => Get.back(result: true)),
          ],
        ),
      ).animate().fadeIn(duration: AppMotion.fast).scaleXY(begin: 0.92, curve: Curves.easeOutBack),
    );
  }
}
