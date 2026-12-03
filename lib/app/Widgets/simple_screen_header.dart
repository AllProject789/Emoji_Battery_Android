import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../data/services/tap_analytics.dart';

/// Sub-screen header: back chevron + centered bold title (+ optional trailing).
/// Same as nutrition_tracker's SimpleScreenHeader. Put it above the scroll view so it stays pinned.
class SimpleScreenHeader extends StatelessWidget {
  const SimpleScreenHeader({super.key, required this.title, this.trailing, this.onBack});

  final String title;
  final Widget? trailing;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56.h,
      child: Row(
        children: [
          IconButton(
            onPressed: onBack ?? Get.back,
            icon: TrackTap(
              'back',
              child: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 22.r),
            ),
          ),
          Expanded(
            child: Text(title, textAlign: TextAlign.center, style: AppTextStyles.title(fontSize: 22)),
          ),
          SizedBox(width: 48.w, child: trailing),
        ],
      ),
    );
  }
}
