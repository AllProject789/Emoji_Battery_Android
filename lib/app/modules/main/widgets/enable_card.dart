import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../Widgets/custom_btn.dart';
import '../../../data/app_strings.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

/// Home top card (reference). Before Accessibility is allowed: "Enable emoji battery to begin" + Start.
/// After: "Enable or disable the emoji battery" + switch (in-app on/off, keeps the permission).
class EnableCard extends StatelessWidget {
  const EnableCard({super.key, required this.allowed, required this.on, required this.onStart, required this.onToggle});

  final bool allowed;
  final bool on;
  final VoidCallback onStart;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minHeight: 56.h),
    padding: EdgeInsets.fromLTRB(10.w, 5.h, 10.w, 5.h),
    decoration: BoxDecoration(
      color: AppColors.surfaceTint,
      borderRadius: BorderRadius.circular(AppRadii.md.r),
      border: Border.all(color: AppColors.primary, width: 1.5),
      boxShadow: AppShadows.soft,
    ),
    child: Row(
      children: [
        Expanded(
          child: AnimatedSwitcher(
            duration: AppMotion.fast,
            child: Text(
              allowed ? AppStrings.enableOrDisable : AppStrings.enableToBegin,
              key: ValueKey(allowed),
              style: AppTextStyles.subtitle(fontSize: 14).copyWith(height: 1.15),
            ),
          ),
        ),
        SizedBox(width: 8.w),
        AnimatedSwitcher(
          duration: AppMotion.fast,
          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
          child: allowed
              ? Switch(key: const ValueKey('switch'), value: on, onChanged: onToggle)
              : SmallGradientPill(key: const ValueKey('start'), title: AppStrings.start, onPressed: onStart),
        ),
      ],
    ),
  );
}

/// Home card under [EnableCard] (Xiaomi / Redmi / POCO and other phones that stop the overlay when the app is
/// swiped away): text + "Set up" (opens the phone's Autostart page) + X to remove the card.
class KeepAliveCard extends StatelessWidget {
  const KeepAliveCard({super.key, required this.onSetUp, required this.onClose});

  final VoidCallback onSetUp;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minHeight: 56.h),
    padding: EdgeInsets.fromLTRB(10.w, 5.h, 4.w, 5.h),
    decoration: BoxDecoration(
      color: AppColors.surfaceTint,
      borderRadius: BorderRadius.circular(AppRadii.md.r),
      border: Border.all(color: AppColors.primary, width: 1.5),
      boxShadow: AppShadows.soft,
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(AppStrings.keepAliveText, style: AppTextStyles.subtitle(fontSize: 14).copyWith(height: 1.15)),
        ),
        SizedBox(width: 8.w),
        SmallGradientPill(title: AppStrings.setUp, onPressed: onSetUp),
        IconButton(
          onPressed: onClose,
          visualDensity: VisualDensity.compact,
          icon: Icon(Icons.close_rounded, size: 20.r, color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}
