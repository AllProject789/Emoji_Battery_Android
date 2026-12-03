import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Green pill toast sliding from the top
/// ("Your battery icon has set successfully!"). No context needed.
void showAppToast(String message, {bool success = true}) {
  final overlay = Get.key.currentState?.overlay;
  if (overlay == null) return;
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) => Positioned(
      top: MediaQuery.of(ctx).padding.top + 64.h,
      left: 24.w,
      right: 24.w,
      child: IgnorePointer(
        child:
            Material(
                  color: Colors.transparent,
                  child: Center(
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                      decoration: BoxDecoration(
                        color: success ? AppColors.success : AppColors.error,
                        borderRadius: BorderRadius.circular(AppRadii.pill.r),
                        boxShadow: AppShadows.soft,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            success ? Icons.check_circle_rounded : Icons.error_rounded,
                            color: AppColors.white,
                            size: 20.r,
                          ),
                          SizedBox(width: 8.w),
                          Flexible(
                            child: Text(message, style: AppTextStyles.subtitle(color: AppColors.white, fontSize: 14)),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
                .animate(
                  onComplete: (_) => Future.delayed(const Duration(milliseconds: 1600), () {
                    if (entry.mounted) entry.remove();
                  }),
                )
                .fadeIn(duration: AppMotion.medium)
                .slideY(begin: -0.6, curve: Curves.easeOutBack),
      ),
    ),
  );
  overlay.insert(entry);
}
